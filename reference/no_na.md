# Reject missing values

`no_na(T)` accepts values of type `T` only when none are `NA`.

## Usage

``` r
no_na(t)
```

## Arguments

- t:

  A type or value accepted by
  [`as_type()`](https://davzim.github.io/rdantic/reference/as_type.md).

## Value

A type.

## Examples

``` r
no_na(num)(c(1, 2))
#> [1] 1 2
try(no_na(num)(c(1, NA)))
#> Error : 1 validation problem in no_na(num)
#>   <value>  expected no_na(num), got num[2]  -- contains NA
```
