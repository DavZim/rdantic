# Convert an instance to a list

Convert an instance to a list

## Usage

``` r
# S3 method for class 'typed_instance'
as.list(x, ...)
```

## Arguments

- x:

  An instance.

- ...:

  Ignored.

## Value

A named list.

## Examples

``` r
Rgb <- struct("Rgb", r = int[1], g = int[1], b = int[1])
as.list(Rgb(r = 1, g = 2, b = 3)) |> str()
#> List of 3
#>  $ r: int 1
#>  $ g: int 2
#>  $ b: int 3
```
