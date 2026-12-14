# Validate a value

Validates `x` against `t`. Returns the validated value or throws an
error.

## Usage

``` r
parse_as(t, x)
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

- x:

  Value to validate.

## Value

The validated value, possibly coerced.

## Examples

``` r
parse_as(int, c(1, 2))
#> [1] 1 2
try(parse_as(int[1], "3"))
#> Error : 1 validation problem in int[1]
#>   <value>  expected int[1], got chr[1] "3"  -- strings are never parsed implicitly
```
