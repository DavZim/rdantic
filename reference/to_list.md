# Convert instances to lists

Converts nested instances recursively; other values keep their shape.

## Usage

``` r
to_list(x)
```

## Arguments

- x:

  An instance or any other value.

## Value

The same structure with instances replaced by named lists.

## Examples

``` r
Point <- struct("Point", x = num[1], y = num[1])
Route <- struct("Route", start = Point)
to_list(Route(start = Point(x = 1, y = 2)))
#> $start
#> $start$x
#> [1] 1
#> 
#> $start$y
#> [1] 2
#> 
#> 
```
