# Runtime types for R values

Declare a type once, then validate values as they enter your code.

## Details

Main entry points:

- [primitives](https://davzim.github.io/rdantic/reference/primitives.md),
  [datetimes](https://davzim.github.io/rdantic/reference/datetimes.md),
  [`fct()`](https://davzim.github.io/rdantic/reference/fct.md)

- [`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md),
  [`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md),
  [`frame()`](https://davzim.github.io/rdantic/reference/frame.md),
  [`struct()`](https://davzim.github.io/rdantic/reference/struct.md)

- [`fn()`](https://davzim.github.io/rdantic/reference/fn.md),
  [`parse_as()`](https://davzim.github.io/rdantic/reference/parse_as.md),
  [`try_parse()`](https://davzim.github.io/rdantic/reference/try_parse.md),
  [`from_json()`](https://davzim.github.io/rdantic/reference/from_json.md),
  [`to_json()`](https://davzim.github.io/rdantic/reference/to_json.md),
  [`schema()`](https://davzim.github.io/rdantic/reference/schema.md)

## Options

- `rdantic.strict = TRUE` disables coercion.

- `rdantic.check = FALSE` disables checks in
  [`fn()`](https://davzim.github.io/rdantic/reference/fn.md).

## See also

Useful links:

- <https://github.com/DavZim/rdantic/>

- <https://davzim.github.io/rdantic/>

- Report bugs at <https://github.com/DavZim/rdantic/issues>

## Author

**Maintainer**: David Zimmermann-Kollenda
<david_j_zimmermann@hotmail.com>

Authors:

- David Zimmermann-Kollenda <david_j_zimmermann@hotmail.com>

## Examples

``` r
# a struct checks its fields on creation and on assignment
User <- struct("User", id = int[1], name = chr[1], email = opt(chr[1]))
u <- User(id = 1, name = "Ada")
u
#> <User>
#>   id    : 1L
#>   name  : "Ada"
#>   email : NULL
#> 
try(User(id = "x", name = "Ada"))
#> Error : 1 validation problem in User
#>   $id  expected int[1], got chr[1] "x"  -- strings are never parsed implicitly
try(u$id <- "2")
#> Error : 1 validation problem in User
#>   $id  expected int[1], got chr[1] "2"  -- strings are never parsed implicitly

# parse_as() throws, try_parse() returns the problems instead
parse_as(int[1], 3)
#> [1] 3
try(parse_as(int[1], 1.5))
#> Error : 1 validation problem in int[1]
#>   <value>  expected int[1], got num[1] 1.5  -- not a whole number
try_parse(int[1], 1.5)
#> $ok
#> [1] FALSE
#> 
#> $value
#> NULL
#> 
#> $problems
#> $problems[[1]]
#> $problems[[1]]$path
#> [1] ""
#> 
#> $problems[[1]]$expected
#> [1] "int[1]"
#> 
#> $problems[[1]]$got
#> [1] "num[1] 1.5"
#> 
#> $problems[[1]]$hint
#> [1] "not a whole number"
#> 
#> 
#> 

# typed functions check arguments and return value
double <- fn(x = int[1], ~ int[1], { x * 2L })
double(2)
#> [1] 4
try(double("a"))
#> Error : 1 validation problem in double()
#>   x  expected int[1], got chr[1] "a"  -- strings are never parsed implicitly

# JSON in, JSON out, and a JSON Schema
from_json(User, '{"id": 1, "name": "Ada"}')
#> <User>
#>   id    : 1L
#>   name  : "Ada"
#>   email : NULL
#> 
try(from_json(User, '{"id": "a", "name": "Ada"}'))
#> Error : 1 validation problem in User
#>   $id  expected int[1], got chr[1] "a"  -- strings are never parsed implicitly
to_json(User(id = 1, name = "Ada"))
#> {
#>   "id": 1,
#>   "name": "Ada",
#>   "email": null
#> } 
to_json(schema(User))
#> {
#>   "type": "object",
#>   "title": "User",
#>   "properties": {
#>     "id": {
#>       "type": "integer"
#>     },
#>     "name": {
#>       "type": "string"
#>     },
#>     "email": {
#>       "type": ["string", "null"]
#>     }
#>   },
#>   "required": [
#>     "id",
#>     "name"
#>   ],
#>   "additionalProperties": false
#> } 

# strict mode turns off coercion
int(c(1, 2))
#> [1] 1 2
options(rdantic.strict = TRUE)
try(int(c(1, 2)))
#> Error : 1 validation problem in int
#>   <value>  expected int, got num[2]  -- rdantic.strict = TRUE, so no coercion was attempted
options(rdantic.strict = FALSE)

# check = FALSE turns off the checks in fn()
options(rdantic.check = FALSE)
try(double("a"))
#> Error in x * 2L : non-numeric argument to binary operator
options(rdantic.check = TRUE)
```
