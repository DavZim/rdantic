# Factor type

With levels, accepts factors with those levels and converts matching
strings. Without levels, accepts factors without converting.

## Usage

``` r
fct(...)
```

## Arguments

- ...:

  Allowed levels, in order.

## Value

A type.

## See also

[`one_of()`](https://davzim.github.io/rdantic/reference/one_of.md),
[primitives](https://davzim.github.io/rdantic/reference/primitives.md)

## Examples

``` r
# a fixed, ordered set of levels
size <- fct("low", "mid", "high")
size("mid")
#> [1] mid
#> Levels: low mid high

# matching text is converted, the levels stay as declared
levels(size(c("high", "low")))
#> [1] "low"  "mid"  "high"
try(size("enormous"))
#> Error : 1 validation problem in fct("low", "mid", "high")
#>   <value>  expected fct("low", "mid", "high"), got chr[1] "enormous"  -- levels are low, mid, high

# without levels, any factor passes and nothing is converted
fct()(factor("anything"))
#> [1] anything
#> Levels: anything
try(fct()("anything"))
#> Error : 1 validation problem in fct()
#>   <value>  expected fct(), got chr[1] "anything"

# the levels end up in the JSON Schema
schema(size)
#> $type
#> [1] "array"
#> 
#> $items
#> $items$type
#> [1] "string"
#> 
#> $items$enum
#> $items$enum[[1]]
#> [1] "low"
#> 
#> $items$enum[[2]]
#> [1] "mid"
#> 
#> $items$enum[[3]]
#> [1] "high"
#> 
#> 
#> 
```
