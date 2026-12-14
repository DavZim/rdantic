# Convert a value to a type

Accepts an existing type, `NULL`, a struct name, or an S7 class.

## Usage

``` r
as_type(x, env = parent.frame())
```

## Arguments

- x:

  A type, `NULL`, a struct name, or an S7 class.

- env:

  Environment used to look up a struct name.

## Value

A type.

## Examples

``` r
as_type(int)
#> <type> int
as_type(NULL)
#> <type> NULL
as_type("User")
#> <type> User
```
