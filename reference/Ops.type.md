# Combine two types

`A | B` accepts values matching either type. Use `T | NULL` for nullable
values.

## Usage

``` r
# S3 method for class 'type'
Ops(e1, e2)
```

## Arguments

- e1, e2:

  Types or values accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

## Value

A type.

## Examples

``` r
either <- int[1] | chr[1]
either("seven")
#> [1] "seven"
try(either(TRUE))
#> Error : 1 validation problem in int[1] | chr[1]
#>   <value>  expected int[1] | chr[1], got lgl[1] TRUE
(int[1] | NULL)(NULL)
#> NULL
```
