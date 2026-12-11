# Marker for an argument that was not supplied.
.missing_ <- structure(list(), class = "typed_missing")

#' Validate one typed-function argument, including omitted arguments.
#' @noRd
#' @examples
#' rdantic:::.check_arg(int[1], 1, "x")
#' rdantic:::.check_arg(int[1], rdantic:::.missing_, "x")
.check_arg <- function(t, x, name) {
  s <- .spec(t)
  if (inherits(x, "typed_missing")) {
    r <- s$validate(NULL, name) # optional args may be omitted
    if (!.is_bad(r)) return(r)
    return(.bad(name, s$name, "<missing>"))
  }
  s$validate(x, name)
}

#' Validate values passed through typed-function dots.
#' @noRd
#' @examples
#' rdantic:::.check_dots(chr[1], list("a", 2))
.check_dots <- function(t, dots) {
  s <- .spec(t)
  nms <- names(dots)
  probs <- list()
  for (i in seq_along(dots)) {
    label <- if (!is.null(nms) && nzchar(nms[i])) nms[i] else sprintf("..%d", i)
    r <- s$validate(dots[[i]], label)
    if (.is_bad(r)) probs <- c(probs, unclass(r))
  }
  probs
}

#' Format a typed-function name for errors.
#' @noRd
#' @examples
#' rdantic:::.fn_name(quote(greet("Ada")))
#' rdantic:::.fn_name(quote((function(x) x)(1)))
.fn_name <- function(call) {
  f <- if (length(call)) call[[1]] else NULL
  if (is.name(f)) paste0(as.character(f), "()") else "<typed fn>()"
}

#' Type for any typed function
#'
#' Accepts functions created by [fn()]. Use [fn_type()] to check a signature.
#'
#' @param x A value to validate.
#' @return A type.
#' @export
#' @examples
#' # functions made by fn() pass
#' f <- fn(x = int[1], ~ int[1], { x })
#' typed_fn(f)
#'
#' # plain functions, base functions and other values fail
#' try(typed_fn(function(x) x))
#' try(typed_fn(mean))
#' try(typed_fn(1))
#' try(typed_fn(NULL))
#'
#' # as an argument type: only typed functions are accepted
#' apply_to <- fn(f = typed_fn, x = int[1], ~ int[1], { f(x) })
#' apply_to(f, 2)
#' try(apply_to(function(x) x, 2))
#'
#' # optional callback
#' maybe <- fn(f = typed_fn | NULL, ~ chr[1], {
#'   if (is.null(f)) "none" else "set"
#' })
#' maybe(NULL)
#' maybe(f)
typed_fn <- new_type(
  "typed_fn",
  function(x, path) {
    if (inherits(x, "typed_fn")) x else .bad(path, "typed_fn", .got(x))
  }
)

# Format a typed-function signature.
.fn_signature <- function(types, ret) {
  args <- vapply(
    names(types),
    function(name) {
      spec <- .spec(types[[name]])
      paste0(
        if (name == "...") "..." else name,
        ": ",
        spec$name,
        if (isTRUE(spec$has_default)) paste0(" = ", deparse1(spec$default))
      )
    },
    ""
  )
  paste0("<fn> (", paste(args, collapse = ", "), ") -> ", .spec(ret)$name)
}

#' Type for a typed function signature
#'
#' Matches the declared argument names, types, defaults, and return type.
#'
#' @param ... Named argument types and an optional `~ type` return declaration.
#' @return A type.
#' @export
#' @examples
#' # a function with the same signature passes
#' mapper <- fn_type(x = int[1], ~ int[1])
#' inc <- fn(x = int[1], ~ int[1], { x + 1L })
#' mapper(inc)
#'
#' # argument types, names and return type must all match
#' try(mapper(fn(x = num[1], ~ num[1], { x + 1 })))
#' try(mapper(fn(y = int[1], ~ int[1], { y })))
#' try(mapper(fn(x = int[1], ~ chr[1], { "a" })))
#'
#' # extra arguments and plain functions fail
#' try(mapper(fn(x = int[1], z = int[1], ~ int[1], { x })))
#' try(mapper(function(x) x))
#'
#' # defaults are part of the signature
#' with_default <- fn_type(x = int[1] %default% 0L, ~ int[1])
#' try(with_default(inc))
#'
#' # without `~ type` the return type is anything
#' fn_type(x = int[1])(fn(x = int[1], { x }))
#'
#' # as an argument type, to check a callback
#' apply_one <- fn(f = fn_type(x = int[1], ~ int[1]), ~ int[1], { f(1L) })
#' apply_one(inc)
#' try(apply_one(fn(x = num[1], ~ num[1], { x })))
fn_type <- function(...) {
  exprs <- as.list(substitute(list(...)))[-1]
  nms <- names(exprs)
  if (is.null(nms)) nms <- rep("", length(exprs))
  env <- parent.frame()
  is_formula <- function(expr)
    is.call(expr) && identical(expr[[1]], as.name("~")) && length(expr) == 2
  ret_i <- which(nms == "" & vapply(exprs, is_formula, NA))
  unnamed_i <- which(nms == "")
  if (length(ret_i) > 1) stop("fn_type() accepts one return-type formula (~ T)")
  if (length(setdiff(unnamed_i, ret_i)))
    stop("fn_type() argument types must be named")

  arg_i <- which(nms != "")
  types <- lapply(exprs[arg_i], function(expr) as_type(eval(expr, env)))
  names(types) <- nms[arg_i]
  ret <- if (length(ret_i)) as_type(eval(exprs[[ret_i]][[2]], env)) else
    anything
  name <- .fn_signature(types, ret)
  key <- function(type) {
    spec <- .spec(type)
    list(
      name = spec$name,
      has_default = isTRUE(spec$has_default),
      default = if (isTRUE(spec$has_default)) spec$default
    )
  }
  expected <- list(args = lapply(types, key), ret = .spec(ret)$name)

  new_type(
    name,
    function(x, path) {
      if (!inherits(x, "typed_fn")) return(.bad(path, name, .got(x)))
      actual_types <- attr(x, "types")
      actual_ret <- attr(x, "ret")
      actual <- list(args = lapply(actual_types, key), ret = .spec(actual_ret)$name)
      if (identical(expected, actual)) x else
        .bad(path, name, .fn_signature(actual_types, actual_ret))
    },
    args = types,
    ret = ret
  )
}

#' Define a typed function
#'
#' Give each argument a type, optionally declare the return type with `~ T`,
#' then provide the body.
#' Arguments are checked and coerced, and the result is checked.
#'
#' A typed `...` is checked but not coerced.
#' Set `options(rdantic.check = FALSE)`
#' to skip checks globally.
#'
#' @param ... Named argument types, an optional `~ type` return declaration, and
#'   one unnamed body expression.
#' @return A function of class `typed_fn`.
#' @export
#' @seealso [primitives], and `%default%` for argument defaults.
#' @examples
#' # arguments: required, with a default, and a default overridden
#' greet <- fn(name = chr[1], greeting = chr[1] %default% "Hello", ~ chr[1], {
#'   paste0(greeting, ", ", name, "!")
#' })
#' greet("Ada")
#' greet("Ada", greeting = "Hi")
#'
#' # bad input is rejected before the body runs
#' try(greet("Ada", 3))
#' try(greet(c("Ada", "Bob")))
#' try(greet(42))
#' try(greet())
#'
#' # whole numbers are coerced to the declared type
#' half <- fn(x = int[1], ~ int[1], { x / 2 })
#' half(4)
#' try(half(3))
#'
#' # the return value is checked too
#' broken <- fn(x = num[1], ~ chr[1], { x * 2 })
#' try(broken(21))
#'
#' # optional arguments
#' label <- fn(x = int[1] | NULL, ~ chr[1], {
#'   if (is.null(x)) "none" else as.character(x)
#' })
#' label(NULL)
#' label(3)
#'
#' # a typed `...` checks every value
#' total <- fn(... = num, ~ num[1], { sum(...) })
#' total(1, 2, 3)
#' try(total(1, "a"))
#'
#' # body() is the checking code, fn_body() is the code you wrote
#' fn_body(greet)
#'
#' # checks can be turned off globally
#' options(rdantic.check = FALSE)
#' greet(42)
#' options(rdantic.check = TRUE)
fn <- function(...) {
  exprs <- as.list(substitute(list(...)))[-1]
  nms <- names(exprs)
  if (is.null(nms)) nms <- rep("", length(exprs))
  env <- parent.frame()
  is_formula <- function(e)
    is.call(e) && identical(e[[1]], as.name("~")) && length(e) == 2
  arg_i <- which(nms != "")
  ret_i <- which(nms == "" & vapply(exprs, is_formula, NA))
  body_i <- setdiff(which(nms == ""), ret_i)
  if (length(body_i) != 1) stop("fn() needs exactly one body expression")
  if (length(ret_i) > 1) stop("fn() accepts one return-type formula (~ T)")
  .reject_reserved(
    nms[arg_i],
    c(".probs_", ".types_", ".ret_", ".result_", ".r_", ".missing_"),
    "argument"
  )

  types <- lapply(exprs[arg_i], function(e) as_type(eval(e, env)))
  names(types) <- nms[arg_i]
  ret <- if (length(ret_i)) as_type(eval(exprs[[ret_i]][[2]], env)) else
    anything

  f <- function() NULL
  formals(f) <- lapply(types, function(t) {
    s <- .spec(t)
    if (isTRUE(s$has_default)) s$default else quote(expr = )
  })
  body(f) <- exprs[[body_i]]
  environment(f) <- env
  user_body <- f

  # Validation owns its bindings; user code runs in its own function frame.
  run <- function(frame, call) {
    args <- list()
    probs <- list()
    .entry({
      for (n in names(types)) {
        if (n == "...") {
          dots <- eval(quote(base::list(...)), frame)
          probs <- c(probs, .check_dots(types[[n]], dots))
          args <- c(args, dots)
        } else {
          absent <- !isTRUE(.spec(types[[n]])$has_default) &&
            eval(as.call(list(base::missing, as.name(n))), frame)
          value <- if (absent) .missing_ else get(n, frame, inherits = FALSE)
          value <- .check_arg(types[[n]], value, n)
          if (.is_bad(value)) probs <- c(probs, unclass(value)) else
            args[n] <- list(value)
        }
      }
    })
    if (length(probs)) .abort(probs, .fn_name(call))
    # quote=TRUE passes language objects as values instead of evaluating them.
    result <- withVisible(do.call(user_body, args, quote = TRUE))
    value <- .entry(.check_arg(ret, result$value, "<return>"))
    if (.is_bad(value)) .abort(value, .fn_name(call))
    if (result$visible) value else invisible(value)
  }
  checked_call <- as.call(list(run, quote(base::environment()), quote(base::sys.call())))
  body(f) <- bquote({
    if (base::isTRUE(base::getOption("rdantic.check", TRUE)))
      .(checked_call)
    else .(exprs[[body_i]])
  })
  attr(f, "types") <- types
  attr(f, "ret") <- ret
  attr(f, "user_body") <- exprs[[body_i]]
  class(f) <- c("typed_fn", "function")
  f
}

#' Get the body of a typed function
#'
#' `body()` returns the code that does the checking.
#' `fn_body()` returns the expression you wrote.
#'
#' @param f A function created by [fn()].
#' @return The body as a call.
#' @export
#' @examples
#' greet <- fn(name = chr[1], ~ chr[1], { paste0("Hello, ", name, "!") })
#' fn_body(greet)
#'
#' # the arguments and return type are available too
#' formals(greet)
#' attr(greet, "ret")
fn_body <- function(f) {
  if (!inherits(f, "typed_fn")) stop("fn_body() needs a function made by fn()")
  attr(f, "user_body")
}

#' Print a typed function's signature
#'
#' @param x A typed function.
#' @param ... Ignored.
#' @return `x`, invisibly.
#' @export
#' @examples
#' print(fn(x = int[1], y = chr[1] %default% "a", ~ chr[1], { paste0(y, x) }))
print.typed_fn <- function(x, ...) {
  types <- attr(x, "types")
  cat(.fn_signature(types, attr(x, "ret")), "\n", sep = "")
  invisible(x)
}
