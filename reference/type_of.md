# Describe an R value

Includes the value's length in the type name.

## Usage

``` r
type_of(x)
```

## Arguments

- x:

  Any R value.

## Value

A string such as `"int[3]"` or `"data.frame[2 x 3]"`.

## Examples

``` r
# atomic vectors: type name and length
type_of(1:3)
#> [1] "int[3]"
type_of(c(1.5, 2))
#> [1] "num[2]"
type_of("a")
#> [1] "chr[1]"
type_of(c(TRUE, NA))
#> [1] "lgl[2]"
type_of(character(0))
#> [1] "chr[0]"

# NULL and lists
type_of(NULL)
#> [1] "NULL"
type_of(list(1, 2))
#> [1] "list[2]"
type_of(list(a = 1))
#> [1] "list[1]"

# dates, factors and data frames
type_of(Sys.Date())
#> [1] "date[1]"
type_of(Sys.time())
#> [1] "datetime[1]"
type_of(factor(c("a", "b")))
#> [1] "factor[2]"
type_of(data.frame(a = 1:2))
#> [1] "data.frame[2 x 1]"

# structs show their name
Point <- struct("Point", x = num[1], y = num[1])
type_of(Point(x = 1, y = 2))
#> [1] "<Point>"

# other classes use their first class name
type_of(1i)
#> [1] "complex[1]"
type_of(as.raw(1))
#> [1] "raw[1]"

# this is the "got" part of error messages
try(int[2](1.5))
#> Error : 1 validation problem in int[2]
#>   <value>  expected int[2], got num[1] 1.5  -- not a whole number
```
