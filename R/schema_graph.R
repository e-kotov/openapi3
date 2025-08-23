#' Produce a simple Graphviz DOT graph of schema references
#'
#' Draws edges from a schema to other schemas it references via properties' `$ref`
#' or via `allOf`. Useful for quick visual inspection.
#'
#' @param api An `oa3_api` from `oa3_read_api()`.
#' @param focus Optional character vector of schema names to include (and their neighbors).
#' @return A character string containing Graphviz DOT.
#' @export
oa3_schema_graphviz_dot <- function(api, focus = NULL) {
  stopifnot(inherits(api, "oa3_api"))
  schemas <- api$components$schemas %||% list()
  if (!length(schemas)) {
    return("digraph G { /* no schemas */ }")
  }

  edges <- oa3_schema_edges(api)
  nodes <- unique(c(edges$from, edges$to, names(schemas)))

  if (!is.null(focus) && length(focus)) {
    keep <- unique(c(
      focus,
      edges$from[edges$to %in% focus],
      edges$to[edges$from %in% focus]
    ))
    edges <- edges[edges$from %in% keep | edges$to %in% keep, , drop = FALSE]
    nodes <- unique(c(edges$from, edges$to))
  }

  esc <- function(s) gsub('"', '\\"', s, fixed = TRUE)

  dot <- c("digraph G {", '  rankdir=LR; node [shape=box, fontsize=10];')
  for (n in sort(nodes)) {
    dot <- c(dot, sprintf('  "%s";', esc(n)))
  }
  for (i in seq_len(nrow(edges))) {
    dot <- c(
      dot,
      sprintf('  "%s" -> "%s";', esc(edges$from[i]), esc(edges$to[i]))
    )
  }
  dot <- c(dot, "}")
  paste(dot, collapse = "\n")
}

#' Return schema reference edges as a data.frame
#' @param api An `oa3_api`.
#' @return data.frame with columns `from`, `to`
#' @export
oa3_schema_edges <- function(api) {
  stopifnot(inherits(api, "oa3_api"))
  schemas <- api$components$schemas %||% list()
  out_from <- character()
  out_to <- character()

  .deref <- function(ref) {
    if (!is.character(ref) || !length(ref) || !startsWith(ref, "#/")) {
      return(NULL)
    }
    sub("^#/components/schemas/", "", ref)
  }

  for (from in names(schemas)) {
    sch <- schemas[[from]]

    # allOf references
    if (!is.null(sch$allOf)) {
      for (it in sch$allOf) {
        if (!is.null(it$`$ref`)) {
          to <- .deref(it$`$ref`)
          if (!is.null(to)) {
            out_from <- c(out_from, from)
            out_to <- c(out_to, to)
          }
        }
      }
    }

    # property references
    props <- sch$properties %||% list()
    if (length(props)) {
      for (pn in names(props)) {
        p <- props[[pn]]
        # direct
        if (!is.null(p$`$ref`)) {
          to <- .deref(p$`$ref`)
          if (!is.null(to)) {
            out_from <- c(out_from, from)
            out_to <- c(out_to, to)
          }
        }
        # arrays
        if (!is.null(p$items) && !is.null(p$items$`$ref`)) {
          to <- .deref(p$items$`$ref`)
          if (!is.null(to)) {
            out_from <- c(out_from, from)
            out_to <- c(out_to, to)
          }
        }
      }
    }
  }

  data.frame(from = out_from, to = out_to, stringsAsFactors = FALSE)
}
