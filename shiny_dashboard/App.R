library(shiny)

# Load the cleaned IMPC data from either the GitHub repository root
# (when app.R is inside shiny_dashboard/) or a local project folder.
data_file <- if (file.exists("../files_clean_FINAL.csv")) {
  "../files_clean_FINAL.csv"
} else if (file.exists("files_clean_FINAL.csv")) {
  "files_clean_FINAL.csv"
} else if (file.exists("files_clean_FINAL (2).csv")) {
  "files_clean_FINAL (2).csv"
} else {
  stop("Cleaned IMPC CSV not found. Check the application folder.")
}

impc_data <- read.csv(
  data_file,
  na.strings = c("", "NA"),
  stringsAsFactors = FALSE
)

required <- c(
  "gene_accession_id", "gene_symbol",
  "allele_symbol", "strain_name",
  "parameter_id", "parameter_name",
  "pvalue", "analysis_id", "mouse_life_stage"
)

stopifnot(all(required %in% names(impc_data)))

# I use the gene ID, allele and strain together so I do not mix up genotypes.

impc_data$genotype <- with(
  impc_data,
  paste(
    gene_accession_id,
    ifelse(is.na(allele_symbol),
           "Unknown allele", allele_symbol),
    strain_name,
    sep = " | "
  )
)

genotype_labels <- unique(
  impc_data[c("genotype", "gene_symbol")]
)

genotype_choices <- setNames(
  genotype_labels$genotype,
  paste(
    genotype_labels$gene_symbol,
    genotype_labels$genotype,
    sep = " — "
  )
)

parameter_data <- unique(
  impc_data[
    !is.na(impc_data$parameter_id),
    c("parameter_id", "parameter_name")
  ]
)

parameter_choices <- setNames(
  parameter_data$parameter_id,
  paste(
    parameter_data$parameter_name,
    parameter_data$parameter_id,
    sep = " — "
  )
)

# Plot -log10(p), but limit very small p-values to keep the graphs readable.
# Missing p-values stay missing.

impc_data$score <- ifelse(
  is.na(impc_data$pvalue),
  NA_real_,
  ifelse(
    impc_data$pvalue == 0,
    50,
    pmin(-log10(impc_data$pvalue), 50)
  )
)

# Dashboard layout: three tabs

ui <- fluidPage(
  
  titlePanel("IMPC Mouse Phenotype Explorer"),
  
  p("Interactive exploration of knockout mouse phenotype associations"),
  
  tabsetPanel(
    
    tabPanel(
      "Genotype Explorer",
      
      h3("Phenotype scores for a selected genotype"),
      
      selectInput(
        "selected_genotype",
        "Choose a knockout genotype:",
        choices = genotype_choices,
        selectize = TRUE
      ),
      
      selectInput(
        "threshold",
        "Significance threshold:",
        choices = c(
          "p < 0.05" = "0.05",
          "p < 0.0001" = "0.0001"
        )
      ),
      
      textOutput("genotype_summary"),
      
      uiOutput("genotype_plot_ui"),
      
      h4("Underlying analysis results"),
      tableOutput("genotype_table")
    ),
    
    tabPanel(
      "Phenotype Explorer",
      
      h3("Knockout genotypes for a selected phenotype"),
      
      selectInput(
        "selected_parameter",
        "Choose a phenotype parameter:",
        choices = parameter_choices,
        selectize = TRUE
      ),
      
      textOutput("phenotype_summary"),
      
      uiOutput("phenotype_plot_ui"),
      
      h4("Underlying analysis results"),
      tableOutput("phenotype_table")
    ),
    
    
    tabPanel(
      "Gene Clustering",
      
      h3("Clustering of mouse knockout genotypes"),
      
      p(
        "Explore six representative knockout genotypes ",
        "using shared phenotype significance scores."
      ),
      
      selectInput(
        "cluster_min_coverage",
        "Minimum number of genotypes measured per parameter:",
        choices = c(
          "At least 4 of 6" = 4,
          "At least 5 of 6" = 5,
          "All 6" = 6
        ),
        selected = 4
      ),
      
      textOutput("cluster_summary"),
      
      h4("Phenotype-score heatmap"),
      plotOutput("cluster_plot", height = "650px"),
      
      h4("Hierarchical clustering dendrogram"),
      plotOutput("cluster_dendrogram", height = "400px"),
      
      h4("Shared phenotype measurements"),
      tableOutput("cluster_overlap"),
      
      p(
        "Grey cells indicate missing measurements. ",
        "Scores are -log10(p-values), capped at 10. ",
        "Clustering is exploratory and does not measure ",
        "the direction or magnitude of biological effects."
      )
    )
  )
)

# Calculations and plots for the dashboard

server <- function(input, output, session) {
  
  # Genotype selection (first tab)
  
  selected_genotype_data <- reactive({
    
    req(input$selected_genotype)
    
    impc_data[
      impc_data$genotype == input$selected_genotype,
    ]
    
  })
  
  
    
    # Summary for the selected genotype
    
    output$genotype_summary <- renderText({
      
      x <- selected_genotype_data()
      
      paste(
        "Analysis records:", nrow(x),
        "| Distinct phenotype parameters:",
        length(unique(na.omit(x$parameter_id))),
        "| Significant results (p < 0.05):",
        sum(x$pvalue < 0.05, na.rm = TRUE)
      )
      
    })
    
    # Clustering code continues below
    
  
  
  # Clustering: compare six selected knockout genotypes
  
  cluster_data <- reactive({
    
    selected <- data.frame(
      gene = c(
        "Nxn", "Prkab1", "Ap4e1",
        "Rnf10", "Dnase1l2", "Dbn1"
      ),
      id = c(
        "MGI:109331", "MGI:1336167",
        "MGI:1336993", "MGI:1859162",
        "MGI:1913955", "MGI:1931838"
      ),
      allele = c(
        "Nxn<tm1b(EUCOMM)Wtsi>",
        "Prkab1<tm1b(KOMP)Wtsi>",
        "Ap4e1<tm1b(KOMP)Wtsi>",
        "Rnf10<tm1b(KOMP)Wtsi>",
        "Dnase1l2<tm1.1(KOMP)Wtsi>",
        "Dbn1<tm1b(KOMP)Wtsi>"
      ),
      strain = c(
        "C57BL/6N", "C57BL/6N",
        "C57BL/6NCrl", "C57BL/6NTac",
        "C57BL/6N", "C57BL/6NCrl"
      ),
      stringsAsFactors = FALSE
    )
    
    # Match the full gene/allele/strain combination, not just the gene symbol.
    d <- merge(
      impc_data,
      selected,
      by.x = c(
        "gene_accession_id",
        "allele_symbol",
        "strain_name"
      ),
      by.y = c("id", "allele", "strain")
    )
    
    d <- d[
      !is.na(d$parameter_id) &
        !is.na(d$pvalue) &
        d$pvalue >= 0 &
        d$pvalue <= 1,
    ]
    
    # Start with parameters tested in at least 100 genes.
    gp <- unique(impc_data[
      !is.na(impc_data$parameter_id) &
        !is.na(impc_data$pvalue) &
        impc_data$pvalue >= 0 &
        impc_data$pvalue <= 1,
      c("gene_accession_id", "parameter_id")
    ])
    
    common <- names(which(
      table(gp$parameter_id) >= 100
    ))
    
    d <- d[d$parameter_id %in% common, ]
    
    # Then keep parameters measured in enough of these six genotypes.
    presence <- unique(d[c("gene", "parameter_id")])
    
    coverage <- table(presence$parameter_id)
    
    params <- names(coverage[
      coverage >= as.numeric(input$cluster_min_coverage)
    ])
    
    validate(
      need(length(params) >= 2,
           "Not enough shared phenotype parameters.")
    )
    
    d <- d[d$parameter_id %in% params, ]
    
    # Turn p-values into scores (maximum 10 for this heatmap).
    d$score <- -log10(pmax(d$pvalue, 1e-10))
    
    # If there are multiple analyses for a cell, use their median score.
    agg <- aggregate(
      score ~ gene + parameter_id,
      data = d,
      FUN = median
    )
    
    # Rows are genotypes and columns are parameters. Leave gaps as NA.
    mat <- matrix(
      NA_real_,
      nrow = nrow(selected),
      ncol = length(params),
      dimnames = list(selected$gene, params)
    )
    
    for (i in seq_len(nrow(agg))) {
      mat[agg$gene[i], agg$parameter_id[i]] <-
        agg$score[i]
    }
    
    # Record the number of parameters each pair actually shares.
    overlap <- tcrossprod(!is.na(mat))
    storage.mode(overlap) <- "integer"
    
    # Only compare observed scores shared by both genotypes.
    n <- nrow(mat)
    distance <- matrix(
      0, n, n,
      dimnames = list(rownames(mat), rownames(mat))
    )
    
    for (i in seq_len(n - 1)) {
      for (j in (i + 1):n) {
        
        shared <- !is.na(mat[i, ]) &
          !is.na(mat[j, ])
        
        if (sum(shared) < 3) {
          validate(need(
            FALSE,
            "Insufficient shared data for clustering."
          ))
        }
        
        distance[i, j] <- sqrt(mean(
          (mat[i, shared] - mat[j, shared])^2
        ))
        
        distance[j, i] <- distance[i, j]
      }
    }
    
    hc <- hclust(
      as.dist(distance),
      method = "average"
    )
    
    list(
      mat = mat,
      hc = hc,
      overlap = overlap,
      params = params,
      coverage = round(mean(!is.na(mat)) * 100, 1)
    )
  })
  
  
  # Short summary above the clustering plots
  
  output$cluster_summary <- renderText({
    
    x <- cluster_data()
    
    paste0(
      "Genotypes: ", nrow(x$mat),
      " | Phenotype parameters: ", ncol(x$mat),
      " | Observed coverage: ", x$coverage, "%"
    )
  })
  
  
  # Heatmap
  
  output$cluster_plot <- renderPlot({
    
    x <- cluster_data()
    
    # image() draws the first row at the bottom, so reverse the order.
    ordered <- x$mat[
      rev(x$hc$order), ,
      drop = FALSE
    ]
    
    plot_values <- ordered
    plot_values[is.na(plot_values)] <- -1
    
    colours <- colorRampPalette(
      c("#f7fbff", "#6baed6", "#08306b")
    )(100)
    
    breaks <- c(
      -1.5,
      seq(0, 10, length.out = 101)
    )
    
    par(mar = c(12, 7, 4, 8))
    
    image(
      x = seq_len(ncol(plot_values)),
      y = seq_len(nrow(plot_values)),
      z = t(plot_values),
      col = c("grey75", colours),
      breaks = breaks,
      axes = FALSE,
      xlab = "",
      ylab = "",
      main = "Phenotype significance-score heatmap"
    )
    
    axis(
      1,
      at = seq_len(ncol(plot_values)),
      labels = colnames(plot_values),
      las = 2,
      cex.axis = 0.8
    )
    
    axis(
      2,
      at = seq_len(nrow(plot_values)),
      labels = rownames(plot_values),
      las = 2,
      cex.axis = 0.9
    )
    
    box()
    
    legend(
      x = ncol(plot_values) + 0.8,
      y = nrow(plot_values),
      title = "-log10(p)",
      legend = c("0", "2.5", "5", "7.5",
                 "10", "Missing"),
      fill = c(
        colours[1],
        colours[25],
        colours[50],
        colours[75],
        colours[100],
        "grey75"
      ),
      bty = "n",
      cex = 0.8,
      xpd = TRUE
    )
    
  })
  
  
  # Dendrogram from the same distance matrix
  
  output$cluster_dendrogram <- renderPlot({
    
    x <- cluster_data()
    
    par(mar = c(7, 5, 3, 2))
    
    plot(
      x$hc,
      main = "Hierarchical clustering",
      xlab = "",
      ylab = "Dissimilarity",
      sub = "",
      hang = -1,
      cex = 1
    )
    
  })
  
  
  # Table showing how many measurements each pair shares
  
  output$cluster_overlap <- renderTable({
    
    x <- cluster_data()
    
    data.frame(
      Gene = rownames(x$overlap),
      x$overlap,
      check.names = FALSE,
      row.names = NULL
    )
    
  }, rownames = FALSE)
  
  
  output$genotype_plot_ui <- renderUI({
    
    x <- selected_genotype_data()
    
    plot_height <- max(500, 22 * nrow(x))
    
    tagList(
      
      # Scrollable graph
      div(
        style = "max-height:650px; overflow-y:auto;",
        
        plotOutput(
          "genotype_plot",
          height = paste0(plot_height, "px")
        )
      ),
      
      # Legend below the graph
      div(
        style = paste0(
          "display:flex; flex-wrap:wrap;",
          "gap:24px; padding:12px 0 18px 18px;",
          "font-size:14px;"
        ),
        
        tags$span(
          tags$span(style = "color:firebrick;", "● "),
          "Significant"
        ),
        
        tags$span(
          tags$span(style = "color:steelblue;", "● "),
          "Not significant"
        )
      )
    )
  })
  
      
  
  output$genotype_plot <- renderPlot({
    
    x <- selected_genotype_data()
    
    x <- x[!is.na(x$score), ]
    
    validate(
      need(nrow(x) > 0,
           "No numerical p-values available.")
    )
    
    x <- x[order(x$score), ]
    
    significant <- x$pvalue <
      as.numeric(input$threshold)
    
    point_colours <- ifelse(
      significant, "firebrick", "steelblue"
    )
    
    labels <- paste(
      x$parameter_name,
      x$mouse_life_stage,
      x$analysis_id,
      sep = " | "
    )
    
    par(mar = c(5, 18, 4, 2))
    
    plot(
      x$score,
      seq_len(nrow(x)),
      pch = 19,
      col = point_colours,
      yaxt = "n",
      ylab = "",
      xlab = "-log10(p-value), capped at 50",
      ylim = c(0.5, nrow(x) + 0.5),
      xlim = c(0, max(5, x$score, na.rm = TRUE))
    )
    
    axis(
      2,
      at = seq_len(nrow(x)),
      labels = labels,
      las = 2,
      cex.axis = 0.6
    )
    
    abline(
      v = -log10(as.numeric(input$threshold)),
      lty = 2,
      col = "darkred"
    )
    
    

  })

  output$genotype_table <- renderTable({
    
    x <- selected_genotype_data()
    
    x[c(
      "parameter_name", "mouse_life_stage",
      "analysis_id", "pvalue"
    )]
    
  })
  
  # Phenotype selection (second tab)
  
  selected_phenotype_data <- reactive({
    
    req(input$selected_parameter)
    
    impc_data[
      !is.na(impc_data$parameter_id) &
        impc_data$parameter_id == input$selected_parameter,
    ]
    
  })
  
  output$phenotype_summary <- renderText({
    
    x <- selected_phenotype_data()
    
    paste(
      "Analysis records:", nrow(x),
      "| Distinct genotype combinations:",
      length(unique(x$genotype))
    )
    
  })
  
  output$phenotype_plot_ui <- renderUI({
    
    x <- selected_phenotype_data()
    
    div(
      style = "max-height:650px; overflow-y:auto;",
      plotOutput(
        "phenotype_plot",
        height = paste0(max(500, 22 * nrow(x)), "px")
      )
    )
    
  })
  
  output$phenotype_plot <- renderPlot({
    
    x <- selected_phenotype_data()
    x <- x[!is.na(x$score), ]
    
    validate(
      need(nrow(x) > 0,
           "No numerical p-values available.")
    )
    
    x <- x[order(x$score), ]
    
    labels <- paste(
      x$gene_symbol,
      x$strain_name,
      x$analysis_id,
      sep = " | "
    )
    
    par(mar = c(5, 15, 4, 2))
    
    plot(
      x$score,
      seq_len(nrow(x)),
      pch = 19,
      col = ifelse(x$pvalue < 0.05,
                   "firebrick", "steelblue"),
      yaxt = "n",
      ylab = "",
      xlab = "-log10(p-value), capped at 50",
      ylim = c(0.5, nrow(x) + 0.5),
      xlim = c(0, max(5, x$score, na.rm = TRUE))
    )
    
    axis(
      2,
      at = seq_len(nrow(x)),
      labels = labels,
      las = 2,
      cex.axis = 0.65
    )
    
    abline(
      v = -log10(0.05),
      col = "darkred",
      lty = 2
    )
    
  })
  
  
  output$phenotype_table <- renderTable({
    
    x <- selected_phenotype_data()
    
    x[c(
      "gene_symbol", "allele_symbol",
      "strain_name", "analysis_id", "pvalue"
    )]
    
  })
  
  }  # END OF SERVER FUNCTION
  
  # Start the Shiny app
  shinyApp(ui = ui, server = server)
  
