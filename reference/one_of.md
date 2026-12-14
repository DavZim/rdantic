# Accept one of several literal values

Values must match both the value and its type.

## Usage

``` r
one_of(...)
```

## Arguments

- ...:

  Allowed values.

## Value

A type.

## See also

[`fct()`](https://davzim.github.io/rdantic/reference/fct.md) for a
factor result.

## Examples

``` r
role <- one_of("admin", "user")
role("admin")
#> [1] "admin"
try(role("root"))
#> Error : 1 validation problem in one_of("admin", "user")
#>   <value>  expected one_of("admin", "user"), got chr[1] "root"
try(one_of("1", "2")(1))
#> Error : 1 validation problem in one_of("1", "2")
#>   <value>  expected one_of("1", "2"), got num[1] 1  -- the literals have a different type
```
