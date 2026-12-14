# Types in depth

``` r

library(rdantic)
#> 
#> Attaching package: 'rdantic'
#> The following object is masked from 'package:graphics':
#> 
#>     frame
#> The following object is masked from 'package:base':
#> 
#>     date
```

> If you don’t have a basic understanding of how types and rdantic work
> in general, you might want to start with the Readme or the [structs
> vignette](https://davzim.github.io/rdantic/articles/structs.md) first.

Types say what data is allowed. Call a type on a value to check it, or
use it as a field in
[`struct()`](https://davzim.github.io/rdantic/reference/struct.md) or an
argument in [`fn()`](https://davzim.github.io/rdantic/reference/fn.md).

All types at a glance:

| Type | Accepts | Section or vignette |
|----|----|----|
| `int`, `num`, `chr`, `lgl` | atomic vectors of any length | Primitives |
| `T[n]`, `T[rule]` | `T` with a fixed length or a rule | Length, Rules |
| `A \| B`, `opt(T)` | either type, or `T` or `NULL` | Unions |
| `T %default% x` | `T`, with a default for missing values | Unions |
| `one_of("a", "b")` | exactly these values | Enums |
| `no_na(T)` | `T` without `NA` | Enums and missing values |
| `anything`, `null_t` | any value, only `NULL` | Unions |
| `list_of(T)`, `map_of(T)` | unnamed list, named list of `T` | [containers](https://davzim.github.io/rdantic/articles/containers.md) |
| `list_of(a = T, b = T)` | list with fixed keys | [containers](https://davzim.github.io/rdantic/articles/containers.md) |
| `frame(col = T, ...)` | data.frame with typed columns | [containers](https://davzim.github.io/rdantic/articles/containers.md) |
| `date`, `datetime`, `fct(...)` | `Date`, `POSIXct`, factor with fixed levels | [temporal-types](https://davzim.github.io/rdantic/articles/temporal-types.md) |
| `struct("Name", f = T)`, `ref("Name")` | record, reference to a struct by name | [structs](https://davzim.github.io/rdantic/articles/structs.md) |
| `fn_type(a = T, ~ R)` | a function with this signature | [typed-functions](https://davzim.github.io/rdantic/articles/typed-functions.md) |
| [`type_from()`](https://davzim.github.io/rdantic/reference/type_from.md), [`new_type()`](https://davzim.github.io/rdantic/reference/new_type.md) | your own rule | Your own types |
| S7 class | an S7 object | [s7](https://davzim.github.io/rdantic/articles/s7.md) |

## Primitives

`int`, `num`, `chr` and `lgl` are R’s atomic vectors. Calling a type
returns the value, possibly converted if that loses nothing, or throws
an error if the value doesn’t match the type:

``` r

int(c(1, 2, 3))      # whole doubles become integers
#> [1] 1 2 3
num(2L)              # integers become doubles
#> [1] 2
chr(factor("a"))     # factors become characters
#> [1] "a"
fct("a")             # character becomes factor with level "a"
#> <type> fct("a")
```

Anything else is an error that says what was expected and what arrived:

``` r

int(1.5)
#> Error:
#> ! 1 validation problem in int
#>   <value>  expected int, got num[1] 1.5  -- not a whole number
int("3")
#> Error:
#> ! 1 validation problem in int
#>   <value>  expected int, got chr[1] "3"  -- strings are never parsed implicitly
lgl(1)
#> Error:
#> ! 1 validation problem in lgl
#>   <value>  expected lgl, got num[1] 1  -- 0/1 is not TRUE/FALSE
```

With `options(rdantic.strict = TRUE)` nothing is converted:

``` r

options(rdantic.strict = TRUE)
int(1)
#> Error:
#> ! 1 validation problem in int
#>   <value>  expected int, got num[1] 1  -- rdantic.strict = TRUE, so no coercion was attempted
options(rdantic.strict = FALSE)
```

## Length

A type without a length is a vector of any length. `T[n]` fixes it by
requiring the vector to have length `n`. `T[1]` is a scalar (length 1).

``` r

int[3](c(1, 2, 3))
#> [1] 1 2 3
int[1](c(1, 2))
#> Error:
#> ! 1 validation problem in int[1]
#>   <value>  expected int[1], got num[2]  -- length is 2, not 1
```

For a range, use `length(.)`. Inside `[ ]`, `.` is the whole vector:

``` r

int[length(.) <= 3](c(1, 2))
#> [1] 1 2
int[length(.) <= 3](1:4)
#> Error:
#> ! 1 validation problem in int[length(.) <= 3]
#>   <value>  expected int[length(.) <= 3], got int[4]
```

## Rules

Any expression with `.` inside `[ ]` is a rule. It must be `TRUE` for
every element. The rule’s code is part of the type’s name, so the error
shows it:

``` r

num[. > 0](c(1, 2))
#> [1] 1 2
num[. > 0](c(1, -2))
#> Error:
#> ! 1 validation problem in num[. > 0]
#>   <value>  expected num[. > 0], got num[2]  -- fails at element 2
chr[1][nchar(.) <= 3]("abcd")
#> Error:
#> ! 1 validation problem in chr[1][nchar(.) <= 3]
#>   <value>  expected chr[1][nchar(.) <= 3], got chr[1] "abcd"
```

Length and rules chain in any order, and a type can be named and reused:

``` r

id <- int[1][. > 0]
id(7)
#> [1] 7
id(0)
#> Error:
#> ! 1 validation problem in int[1][. > 0]
#>   <value>  expected int[1][. > 0], got num[1] 0
```

## Unions, optional values, defaults

`A | B` accepts either. `T | NULL` (or `opt(T)`) means optional:

``` r

(int[1] | chr[1])(7)
#> [1] 7
(int[1] | chr[1])("seven")
#> [1] "seven"
(int[1] | chr[1])(TRUE)
#> Error:
#> ! 1 validation problem in int[1] | chr[1]
#>   <value>  expected int[1] | chr[1], got lgl[1] TRUE

opt(int[1])(NULL)
#> NULL
```

`%default%` is used by structs and functions when a value is missing.
The default is checked right away:

``` r

one_of("admin", "user") %default% "user"
#> <type> one_of("admin", "user")  (default: "user")
int[1] %default% "three"
#> Error:
#> ! 1 validation problem in int[1]
#>   <value>  expected int[1], got chr[1] "three"  -- strings are never parsed implicitly
```

`anything` accepts any value, `null_t` only `NULL`:

``` r

anything(list(1, "a"))
#> [[1]]
#> [1] 1
#> 
#> [[2]]
#> [1] "a"
null_t(NULL)
#> NULL
null_t(1)
#> Error:
#> ! 1 validation problem in NULL
#>   <value>  expected NULL, got num[1] 1
```

## Enums and missing values

``` r

one_of("low", "mid", "high")("mid")
#> [1] "mid"
one_of("low", "mid", "high")("medium")
#> Error:
#> ! 1 validation problem in one_of("low", "mid", "high")
#>   <value>  expected one_of("low", "mid", "high"), got chr[1] "medium"

no_na(num)(c(1, NA))
#> Error:
#> ! 1 validation problem in no_na(num)
#>   <value>  expected no_na(num), got num[2]  -- contains NA
```

Dates and factors are in
[`vignette("temporal-types")`](https://davzim.github.io/rdantic/articles/temporal-types.md).

## Data frames

[`frame()`](https://davzim.github.io/rdantic/reference/frame.md) checks
a data frame column by column. Each column gets a type, so everything
above (length, rules, enums) applies to the values in it:

``` r

pay <- frame(name = chr, gross = num[. >= 0], net = num[. >= 0])

pay(data.frame(name = "Ada", gross = 100, net = 80))
#>   name gross net
#> 1  Ada   100  80
pay(data.frame(name = "Ada", gross = -1, net = 80))
#> Error:
#> ! 1 validation problem in frame(name, gross, net)
#>   $gross  expected num[. >= 0], got num[1] -1
pay(data.frame(name = "Ada", gross = "100", net = 80))
#> Error:
#> ! 1 validation problem in frame(name, gross, net)
#>   $gross  expected num[. >= 0], got chr[1] "100"  -- strings are never parsed implicitly
```

Column rules only see one column. To compare columns, for example `net`
must not exceed `gross`, put a rule on the whole frame. Inside `[ ]`,
`.` is the data frame, and the rule must be `TRUE` for every row:

``` r

pay <- frame(
  name = chr,
  gross = num[. >= 0],
  net = num[. >= 0]
)[all(.$net <= .$gross)]

pay(data.frame(name = "Ada", gross = 100, net = 80))
#>   name gross net
#> 1  Ada   100  80
pay(data.frame(name = c("Ada", "Bob"), gross = c(100, 50), net = c(80, 90)))
#> Error:
#> ! 1 validation problem in frame(name, gross, net)[all(.$net <= .$gross)]
#>   <value>  expected frame(name, gross, net)[all(.$net <= .$gross)], got data.frame[2 x 3]  -- `.$net <= .$gross` fails at row 2
```

The error says which row fails. The same rule applies when the data
comes from JSON:

``` r

from_json(pay, '[{"name": "Ada", "gross": 100, "net": 80}]')
#>   name gross net
#> 1  Ada   100  80
from_json(pay, '[{"name": "Bob", "gross": 50, "net": 90}]')
#> Error:
#> ! 1 validation problem in frame(name, gross, net)[all(.$net <= .$gross)]
#>   <value>  expected frame(name, gross, net)[all(.$net <= .$gross)], got data.frame[1 x 3]  -- `.$net <= .$gross` fails at row 1
```

More on frames, such as `.extra = "forbid"`, in
[containers](https://davzim.github.io/rdantic/articles/containers.md).

## Your own types

[`type_from()`](https://davzim.github.io/rdantic/reference/type_from.md)
builds a type from a predicate. The optional `coerce` function is tried
when the predicate fails. `json` and `scalar` control the JSON Schema
and JSON output.

``` r

hex <- type_from("hex", function(x) is.character(x) && all(grepl("^#[0-9a-f]{6}$", x)))

# if you want to be fancy, you can use a typed function here as well.
hex <- type_from(
  "hex",
  fn(x = chr[1], ~ lgl[1], { grepl("^#[0-9a-f]{6}$", x) })
)
hex("#00ff99")
#> [1] "#00ff99"
hex("green")
#> Error:
#> ! 1 validation problem in hex
#>   <value>  expected hex, got chr[1] "green"
hex(42) # use the typed function's error checking
#> Error:
#> ! 1 validation problem in test()
#>   x  expected chr[1], got num[1] 42

port <- type_from(
  "port",
  function(x) is.integer(x) && length(x) == 1 && x > 0 && x < 65536,
  coerce = as.integer,
  json = "integer",
  scalar = TRUE
)
port(8080)
#> [1] 8080
```

For full control over messages and schema, see
[`vignette("extending-rdantic")`](https://davzim.github.io/rdantic/articles/extending-rdantic.md).

## Other ways to validate

When the type is in a variable, or you don’t want an error:

``` r

parse_as(int[1], 3)            # same as int[1](3)
#> [1] 3
is_valid(int[1], 3.5)          # TRUE or FALSE
#> [1] FALSE
try_parse(int[1], "x")$ok
#> [1] FALSE
```

See
[`vignette("errors-and-validation")`](https://davzim.github.io/rdantic/articles/errors-and-validation.md).
