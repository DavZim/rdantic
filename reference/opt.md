# Make a type optional

Shorthand for `T | NULL`; a string can name a struct.

## Usage

``` r
opt(t)
```

## Arguments

- t:

  A type or struct name.

## Value

A type.

## Examples

``` r
opt(int[1])(NULL)
#> NULL
opt(int[1])(3)
#> [1] 3
```
