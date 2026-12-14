#' Runtime types for R values
#'
#' Declare a type once, then validate values as they enter your code.
#'
#' Main entry points:
#' * [primitives], [datetimes], [fct()]
#' * [list_of()], [map_of()], [frame()], [struct()]
#' * [fn()], [parse_as()], [try_parse()], [from_json()], [to_json()], [schema()]
#'
#' @section Options:
#' * `rdantic.strict = TRUE` disables coercion.
#' * `rdantic.check = FALSE` disables checks in [fn()].
#'
#' @examples
#' # a struct checks its fields on creation and on assignment
#' User <- struct("User", id = int[1], name = chr[1], email = opt(chr[1]))
#' u <- User(id = 1, name = "Ada")
#' u
#' try(User(id = "x", name = "Ada"))
#' try(u$id <- "2")
#'
#' # parse_as() throws, try_parse() returns the problems instead
#' parse_as(int[1], 3)
#' try(parse_as(int[1], 1.5))
#' try_parse(int[1], 1.5)
#'
#' # typed functions check arguments and return value
#' double <- fn(x = int[1], ~ int[1], { x * 2L })
#' double(2)
#' try(double("a"))
#'
#' # JSON in, JSON out, and a JSON Schema
#' from_json(User, '{"id": 1, "name": "Ada"}')
#' try(from_json(User, '{"id": "a", "name": "Ada"}'))
#' to_json(User(id = 1, name = "Ada"))
#' to_json(schema(User))
#'
#' # strict mode turns off coercion
#' int(c(1, 2))
#' options(rdantic.strict = TRUE)
#' try(int(c(1, 2)))
#' options(rdantic.strict = FALSE)
#'
#' # check = FALSE turns off the checks in fn()
#' options(rdantic.check = FALSE)
#' try(double("a"))
#' options(rdantic.check = TRUE)
"_PACKAGE"
