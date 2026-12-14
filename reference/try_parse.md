# Validate without throwing

Validate without throwing

## Usage

``` r
try_parse(t, x)
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- x:

  Value to validate.

## Value

A list with `ok`, `value`, and `problems`.

## Examples

``` r
try_parse(int[1], 1)
#> $ok
#> [1] TRUE
#> 
#> $value
#> [1] 1
#> 
#> $problems
#> list()
#> 
result <- try_parse(int[1], "x")
result$ok
#> [1] FALSE
result$problems[[1]]$hint # Why validation failed
#> [1] "strings are never parsed implicitly"
```
