#' Wrap validation problems in a typed_problems result.
#' @noRd
#' @examples
#' prob <- list(path = "$x", expected = "int", got = "chr[1]")
#' p <- rdantic:::.fail(list(prob))
#' rdantic:::.is_bad(p)
.fail <- function(problems) structure(problems, class = "typed_problems")

#' Create a validation problem.
#' @noRd
#' @examples
#' rdantic:::.bad("$id", "int[1]", "chr[1] \"x\"", "strings are never parsed")
.bad <- function(path, expected, got, hint = NULL)
  .fail(list(list(path = path, expected = expected, got = got, hint = hint)))

#' Report a validation problem
#'
#' Use it inside the `validate` function of [new_type()] to say that a value
#' is not allowed.
#' rdantic adds the problem to the error message, including the path.
#'
#' @param path Where the value sits, as given to `validate`.
#' @param expected What was expected, e.g. `"even"`.
#' @param got What was found, e.g. `type_of(x)`.
#' @param hint Optional extra text shown after the message.
#' @return A problem, to be returned from `validate`.
#' @export
#' @seealso [new_type()], [type_of()]
#' @examples
#' problem("$id", "int[1]", "chr[1]", "use a number")
#'
#' # return it from a validator to reject a value
#' even <- new_type("even", function(x, path) {
#'   if (!is.numeric(x)) return(problem(path, "even", type_of(x)))
#'   if (any(x %% 2 != 0)) return(problem(path, "even", type_of(x), "odd"))
#'   x
#' })
#' even(c(2, 4))
#' try(even(3))
#' try(even("a"))
problem <- function(path, expected, got, hint = NULL)
  .bad(path, expected, got, hint)

#' Check whether a validator returned problems.
#' @noRd
#' @examples
#' rdantic:::.is_bad(1L)
#' rdantic:::.is_bad(rdantic:::.bad("", "int", "chr[1]"))
.is_bad <- function(r) inherits(r, "typed_problems")

#' Set the expected type on top-level problems.
#' @noRd
#' @examples
#' rdantic:::.relabel(rdantic:::.bad("", "int", "num[1] 1.5"), "", "int[1]")
.relabel <- function(r, path, name)
  .fail(lapply(unclass(r), function(p) {
    if (identical(p$path, path)) p$expected <- name
    p
  }))

# Store validation settings for the current call.
.ctx <- new.env(parent = emptyenv())
.ctx$strict <- NULL
.ctx$parsing <- FALSE

#' Read the active strict-coercion setting.
#' @noRd
#' @examples
#' rdantic:::.strict()
.strict <- function()
  if (is.null(.ctx$strict)) isTRUE(getOption("rdantic.strict", FALSE)) else
    .ctx$strict

#' Run validation with a scoped context.
#' @noRd
#' @examples
#' rdantic:::.entry(rdantic:::.strict())
.entry <- function(expr, parsing = FALSE) {
  old_strict <- .ctx$strict
  old_parsing <- .ctx$parsing
  on.exit({
    .ctx$strict <- old_strict
    .ctx$parsing <- old_parsing
  })
  .ctx$strict <- isTRUE(getOption("rdantic.strict", FALSE))
  .ctx$parsing <- parsing || old_parsing
  expr
}

#' Describe an R value
#'
#' Includes the value's length in the type name.
#'
#' @param x Any R value.
#' @return A string such as `"int[3]"` or `"data.frame[2 x 3]"`.
#' @export
#' @examples
#' # atomic vectors: type name and length
#' type_of(1:3)
#' type_of(c(1.5, 2))
#' type_of("a")
#' type_of(c(TRUE, NA))
#' type_of(character(0))
#'
#' # NULL and lists
#' type_of(NULL)
#' type_of(list(1, 2))
#' type_of(list(a = 1))
#'
#' # dates, factors and data frames
#' type_of(Sys.Date())
#' type_of(Sys.time())
#' type_of(factor(c("a", "b")))
#' type_of(data.frame(a = 1:2))
#'
#' # structs show their name
#' Point <- struct("Point", x = num[1], y = num[1])
#' type_of(Point(x = 1, y = 2))
#'
#' # other classes use their first class name
#' type_of(1i)
#' type_of(as.raw(1))
#'
#' # this is the "got" part of error messages
#' try(int[2](1.5))
type_of <- function(x) {
  if (is.null(x)) return("NULL")
  if (inherits(x, "typed_instance")) return(paste0("<", class(x)[1], ">"))
  if (.is_s7_object(x)) return(paste0("<", class(x)[1], ">"))
  if (is.data.frame(x)) return(sprintf("data.frame[%d x %d]", nrow(x), ncol(x)))
  if (inherits(x, "Date")) return(sprintf("date[%d]", length(x)))
  if (inherits(x, "POSIXct")) return(sprintf("datetime[%d]", length(x)))
  if (is.factor(x)) return(sprintf("factor[%d]", length(x)))
  if (is.list(x)) return(sprintf("list[%d]", length(x)))
  base <- if (is.integer(x)) "int" else if (is.double(x)) "num" else if (
    is.character(x)
  )
    "chr" else if (is.logical(x)) "lgl" else class(x)[1]
  sprintf("%s[%d]", base, length(x))
}

#' Describe a value for an error message.
#' @noRd
#' @examples
#' rdantic:::.got(1.5)
#' rdantic:::.got(c(1, 2))
.got <- function(x) {
  t <- type_of(x)
  if (is.null(x) || length(x) != 1) return(t)
  if (inherits(x, c("Date", "POSIXct")) || is.factor(x))
    return(paste0(t, ' "', format(x), '"'))
  if (is.atomic(x)) paste(t, deparse1(x)) else t
}

#' Suggest a matching name.
#' @noRd
#' @examples
#' rdantic:::.did_you_mean("nmae", c("name", "id"))
#' rdantic:::.did_you_mean("zzz", c("name", "id"))
.did_you_mean <- function(name, candidates) {
  if (!length(candidates)) return(NULL)
  d <- utils::adist(name, candidates, ignore.case = TRUE)[1, ]
  i <- which.min(d)
  if (d[i] <= max(2, nchar(name) %/% 3))
    sprintf("did you mean `%s`?", candidates[i]) else NULL
}

#' Reject names reserved by generated code.
#' @noRd
#' @examples
#' rdantic:::.reject_reserved(c("x", "y"), c(".r_"), "argument")
#' try(rdantic:::.reject_reserved(c(".r_"), c(".r_"), "argument"))
.reject_reserved <- function(nms, reserved, what) {
  hit <- intersect(nms, reserved)
  if (length(hit))
    stop(sprintf(
      "%s name `%s` is reserved for rdantic's internals; choose a different name",
      what,
      hit[1]
    ), call. = FALSE)
}

#' Throw a typed validation error.
#' @noRd
#' @examples
#' bad <- rdantic:::.bad("$id", "int[1]", "chr[1] \"x\"")
#' try(rdantic:::.abort(bad, "User"))
.abort <- function(problems, context) {
  problems <- unclass(problems)
  n <- length(problems)
  paths <- vapply(
    problems,
    function(p) if (nzchar(p$path)) p$path else "<value>",
    ""
  )
  lines <- sprintf(
    "  %s  expected %s, got %s%s",
    formatC(paths, width = max(nchar(paths)), flag = "-"),
    vapply(problems, `[[`, "", "expected"),
    vapply(problems, `[[`, "", "got"),
    vapply(
      problems,
      function(p) if (is.null(p$hint)) "" else paste0("  -- ", p$hint),
      ""
    )
  )
  msg <- sprintf(
    "%d validation problem%s in %s\n%s",
    n,
    if (n == 1) "" else "s",
    context,
    paste(lines, collapse = "\n")
  )
  stop(structure(
    class = c("typed_error", "error", "condition"),
    list(message = msg, call = NULL, problems = problems)
  ))
}

#' Throw a typed validation error.
#' @noRd
#' @examples
#' try(rdantic:::.abort_msg("unknown struct `Nope`"))
.abort_msg <- function(msg)
  stop(structure(
    class = c("typed_error", "error", "condition"),
    list(
      message = msg,
      call = NULL,
      problems = list(list(
        path = "",
        expected = "<usable type>",
        got = msg,
        hint = NULL
      ))
    )
  ))
