# Error handling and validation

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

Every failure, from a bare type, a struct or a function, has the same
form: a list of problems. Each has a `path`, what was `expected`, what
was `got`, and sometimes a `hint` after `--`.

``` r

User <- struct("User", id = int[1], name = chr[1])
```

## Throwing errors

A failed validation signals an error of class `typed_error`. The
problems are in `$problems`:

``` r

User(id = "x", name = 1)
#> Error:
#> ! 2 validation problems in User
#>   $id    expected int[1], got chr[1] "x"  -- strings are never parsed implicitly
#>   $name  expected chr[1], got num[1] 1

res <- tryCatch(User(id = "x", name = 1), typed_error = function(e) e$problems)

data.frame(
  path     = vapply(res, `[[`, "", "path"),
  expected = vapply(res, `[[`, "", "expected"),
  got      = vapply(res, `[[`, "", "got")
)
#>    path expected        got
#> 1   $id   int[1] chr[1] "x"
#> 2 $name   chr[1]   num[1] 1
```

## Avoid throwing errors

If bad input is routine (forms, uploads, config files),
[`try_parse()`](https://davzim.github.io/rdantic/reference/try_parse.md)
returns the problems instead. It gives a list with `ok`, `value` and
`problems`:

``` r

r <- try_parse(User, list(id = 1.5, name = "Ada"))
str(r)
#> List of 3
#>  $ ok      : logi FALSE
#>  $ value   : NULL
#>  $ problems:List of 1
#>   ..$ :List of 4
#>   .. ..$ path    : chr "$id"
#>   .. ..$ expected: chr "int[1]"
#>   .. ..$ got     : chr "num[1] 1.5"
#>   .. ..$ hint    : chr "not a whole number"

try_parse(User, list(id = 1, name = "Ada"))$value
#> <User>
#>   id   : 1L
#>   name : "Ada"
```

## Checking validity

[`is_valid()`](https://davzim.github.io/rdantic/reference/is_valid.md)
returns `TRUE` or `FALSE`:

``` r

is_valid(User, list(id = 1, name = "Ada"))
#> [1] TRUE
is_valid(User, list(id = 1.5, name = "Ada"))
#> [1] FALSE
```

## When to use which function

| Wrong input is… | Use |
|----|----|
| a bug in the caller | throw an error, or `tryCatch(..., typed_error = )` |
| routine | `try_parse(T, x)` |
| only a yes/no question | `is_valid(T, x)` |
| and the type is in a variable | `parse_as(T, x)`, same as `T(x)` |

## Turning checks off

`options(rdantic.check = FALSE)` skips the checks of
[`fn()`](https://davzim.github.io/rdantic/reference/fn.md), see
[`vignette("typed-functions")`](https://davzim.github.io/rdantic/articles/typed-functions.md).
Structs and types have no such switch, because a struct instance should
never be invalid.
