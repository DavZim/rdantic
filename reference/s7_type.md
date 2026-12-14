# Use an S7 class as a type

S7 properties are mapped to rdantic types where possible; unmapped
properties accept any value. Lists are parsed into S7 objects using
those property types.

## Usage

``` r
s7_type(cls)
```

## Arguments

- cls:

  An S7 class from
  [`S7::new_class()`](https://rconsortium.github.io/S7/reference/new_class.html).

## Value

A type.

## See also

[`as_s7_class()`](https://davzim.github.io/rdantic/reference/as_s7_class.md)
for the reverse conversion.

## Examples

``` r
if (requireNamespace("S7", quietly = TRUE)) {
  library(S7)

  # base S7: a class with typed properties, checked on creation
  # and on assignment, but only for objects you build with Point()
  Point <- S7::new_class(
    "Point",
    properties = list(x = S7::class_double, y = S7::class_double)
  )
  p <- Point(x = 1, y = 2)
  p@x
  try(Point(x = "a", y = 2))
  try(p@x <- "a")

  # S7 has no way to check a plain list or a function argument
  try(Point(list(x = 1, y = 2)))

  # rdantic: s7_type() turns the class into an rdantic type
  PointType <- s7_type(Point)
  # printing shows the property types, like a struct
  PointType

  # a list is parsed into a Point, using the property types
  from_list(PointType, list(x = 1, y = 2))

  # failures are reported per field, all at once
  try(from_list(PointType, list(x = "a")))

  # extra keys are ignored
  from_list(PointType, list(x = 1, y = 2, z = 3))

  # an existing Point passes, anything else does not
  PointType(p)
  try(PointType(1))

  # together: a typed function that takes S7 objects or plain lists
  norm1 <- fn(pt = PointType, ~ num[1], { abs(pt@x) + abs(pt@y) })
  norm1(p)
  norm1(list(x = -1, y = 2))
  try(norm1(list(x = 1)))

  # S7 validators still run when rdantic builds the object
  Range <- S7::new_class(
    "Range",
    properties = list(lo = S7::class_double, hi = S7::class_double),
    validator = function(self) if (self@lo > self@hi) "lo must be <= hi"
  )
  # this triggers the S7 validator
  from_list(s7_type(Range), list(lo = 1, hi = 3))
  try(from_list(s7_type(Range), list(lo = 3, hi = 1)))

  # the class also gives a JSON Schema
  to_json(schema(PointType))

  # the same in pure rdantic: a rule on the struct checks several fields
  RangeR <- struct("Range", lo = num[1], hi = num[1])[.$lo <= .$hi]
  from_list(RangeR, list(lo = 1, hi = 3))
  try(from_list(RangeR, list(lo = 3, hi = 1)))
}
#> Error in Point(x = "a", y = 2) : <Point> object properties are invalid:
#> - @x must be <double>, not <character>
#> Error in `<Point>@x`() : <Point>@x must be <double>, not <character>
#> Error in Point(list(x = 1, y = 2)) : 
#>   <Point> object properties are invalid:
#> - @x must be <double>, not <list>
#> Error : 2 validation problems in Point
#>   $x  expected num, got chr[1] "a"  -- strings are never parsed implicitly
#>   $y  expected num, got <missing>
#> Error : 1 validation problem in Point
#>   <value>  expected <Point>, got num[1] 1
#> Error : 1 validation problem in norm1()
#>   pt$y  expected num, got <missing>
#> Error in (structure(function (lo = numeric(0), hi = numeric(0))  : 
#>   <Range> object is invalid:
#> - lo must be <= hi
#> Error : 1 validation problem in Range[.$lo <= .$hi]
#>   <value>  expected Range[.$lo <= .$hi], got <Range>  -- `.$lo <= .$hi` is FALSE
```
