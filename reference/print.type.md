# Print a type

Print a type

## Usage

``` r
# S3 method for class 'type'
print(x, ...)
```

## Arguments

- x:

  A type.

- ...:

  Ignored.

## Value

`x`, invisibly.

## Examples

``` r
print(int[1])
#> <type> int[1]
print(int[1][. > 0] %default% 1L)
#> <type> int[1][. > 0]  (default: 1L)

# S7 types list their properties
if (requireNamespace("S7", quietly = TRUE)) {
  Point <- S7::new_class(
    "Point",
    properties = list(x = S7::class_double, y = S7::class_double)
  )
  print(s7_type(Point))
}
#> <s7> Point
#>   x : num
#>   y : num
```
