# Tests for atlases stored as composite (manually traced) SVGs: one SVG per hemisphere and
# view, with each region's <path> identified by a <title> of {region}_{view}_{H}.

write_composite_svg <- function(path, titles) {
  paths <- vapply(seq_along(titles), function(i) {
    x <- 10 + 20 * (i - 1)
    sprintf('<path d="M %d,10 L %d,10 L %d,25 Z"><title>%s</title></path>',
            x, x + 15, x + 15, titles[i])
  }, character(1))
  writeLines(paste0('<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100">',
                    paste(paths, collapse = ""), '</svg>'), path)
}

make_composite_atlas <- function(atlas = "My_Traced_Atlas") {
  dir <- tempfile("composite_atlas_")
  dir.create(dir)
  views <- c("medial", "lateral", "superior", "inferior")
  for (h in c("L", "R")) for (v in views) {
    write_composite_svg(file.path(dir, paste0(atlas, "_", h, "_", v, ".svg")),
                        paste0(c("regionA", "regionB"), "_", v, "_", h))
  }
  ordering <- expand.grid(region = c("regionA", "regionB"), face = views,
                          hemisphere = c("L", "R"), stringsAsFactors = FALSE)
  ordering$plot_order <- ifelse(ordering$region == "regionA", 1, 2)
  list(atlas = atlas, dir = dir, ordering = ordering)
}

test_that(".detect_svg_layout finds composite SVGs for the matching atlas name", {
  a <- make_composite_atlas()
  expect_equal(.detect_svg_layout(a$atlas, a$dir), "composite")
  expect_error(.detect_svg_layout("Different_Atlas", a$dir), "No vector graphics found")
})

test_that(".detect_svg_layout prefers a vectors/ directory", {
  a <- make_composite_atlas()
  dir.create(file.path(a$dir, "vectors"))
  expect_equal(.detect_svg_layout(a$atlas, a$dir), "individual")
})

test_that(".detect_svg_layout errors when no vector graphics exist", {
  expect_error(.detect_svg_layout("Any_Atlas", tempdir()), "No vector graphics found")
})

test_that("composite regions are matched by <title>", {
  a <- make_composite_atlas()
  res <- .read_atlas_data(a$ordering, a$atlas, a$dir, c("medial", "lateral"), "L")
  expect_setequal(unique(res$view), c("medial", "lateral"))
  expect_setequal(unique(res$region), c("regionA", "regionB"))
})

test_that("hemisphere='both' falls back to L/R superior/inferior panels without a combined SVG", {
  a <- make_composite_atlas()
  res <- .read_atlas_data(a$ordering, a$atlas, a$dir, c("superior", "inferior"), "both")
  panels <- unique(paste(res$panel_hemi, res$view))
  expect_setequal(panels, c("L superior", "R superior", "L inferior", "R inferior"))
})

test_that("hemisphere='both' uses the combined SVG when present", {
  a <- make_composite_atlas()
  write_composite_svg(file.path(a$dir, paste0(a$atlas, "_both_superior.svg")),
                      c("regionA_superior_L", "regionB_superior_L",
                        "regionA_superior_R", "regionB_superior_R"))
  res <- .read_atlas_data(a$ordering, a$atlas, a$dir, c("superior", "inferior"), "both")
  panels <- unique(paste(res$panel_hemi, res$view))
  expect_setequal(panels, c("both superior", "L inferior", "R inferior"))
})
