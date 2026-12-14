# Primitive vector types

Validate atomic vectors. Coercion is limited to lossless conversions;
set `options(rdantic.strict = TRUE)` to disable it.

## Usage

``` r
int(x)

num(x)

chr(x)

lgl(x)

anything(x)

null_t(x)
```

## Format

Objects of class `type`.

## Arguments

- x:

  Value to validate.

## See also

[date](https://davzim.github.io/rdantic/reference/datetimes.md),
[`fct()`](https://davzim.github.io/rdantic/reference/fct.md),
[`type_from()`](https://davzim.github.io/rdantic/reference/type_from.md)

## Examples

``` r
# whole doubles become integers, nothing gets rounded
int(c(1, 2))
#> [1] 1 2
try(int(1.5))
#> Error : 1 validation problem in int
#>   <value>  expected int, got num[1] 1.5  -- not a whole number

# integers become doubles
num(2L)
#> [1] 2

# strings are never parsed
try(int("3"))
#> Error : 1 validation problem in int
#>   <value>  expected int, got chr[1] "3"  -- strings are never parsed implicitly
try(num("1.5"))
#> Error : 1 validation problem in num
#>   <value>  expected num, got chr[1] "1.5"  -- strings are never parsed implicitly

# no implicit conversion between types
chr("a")
#> [1] "a"
try(chr(1))
#> Error : 1 validation problem in chr
#>   <value>  expected chr, got num[1] 1
lgl(TRUE)
#> [1] TRUE
try(lgl(1))
#> Error : 1 validation problem in lgl
#>   <value>  expected lgl, got num[1] 1  -- 0/1 is not TRUE/FALSE

# without [ ] any length is accepted, including zero
int(integer(0))
#> integer(0)

# [n] fixes the length
int[2](c(1, 2))
#> [1] 1 2
try(int[2](1))
#> Error : 1 validation problem in int[2]
#>   <value>  expected int[2], got num[1] 1  -- length is 1, not 2

# [rule] checks the values, `.` is the value
num[. > 0](c(1, 2))
#> [1] 1 2
try(num[. > 0](c(1, -2)))
#> Error : 1 validation problem in num[. > 0]
#>   <value>  expected num[. > 0], got num[2]  -- fails at element 2

# & combines conditions inside a rule, chained [ ] work too
num[. > 0 & . < 10](5)
#> [1] 5
try(num[. > 0 & . < 10](12))
#> Error : 1 validation problem in num[. > 0 & . < 10]
#>   <value>  expected num[. > 0 & . < 10], got num[1] 12
try(num[. > 0 & . < 10](-1))
#> Error : 1 validation problem in num[. > 0 & . < 10]
#>   <value>  expected num[. > 0 & . < 10], got num[1] -1
num[. > 0][. < 10](5)
#> [1] 5
try(num[. > 0][. < 10](12))
#> Error : 1 validation problem in num[. > 0][. < 10]
#>   <value>  expected num[. > 0][. < 10], got num[1] 12
int[2][. > 0 & . < 10](c(1, 2))
#> [1] 1 2
try(int[2][. > 0 & . < 10](c(1, 20)))
#> Error : 1 validation problem in int[2][. > 0 & . < 10]
#>   <value>  expected int[2][. > 0 & . < 10], got num[2]  -- fails at element 2

# | allows alternatives, | NULL makes a value optional
(int[1] | chr[1])("seven")
#> [1] "seven"
try((int[1] | chr[1])(TRUE))
#> Error : 1 validation problem in int[1] | chr[1]
#>   <value>  expected int[1] | chr[1], got lgl[1] TRUE
(int[1] | NULL)(NULL)
#> NULL
try((int[1] | NULL)("a"))
#> Error : 1 validation problem in int[1] | NULL
#>   <value>  expected int[1] | NULL, got chr[1] "a"  -- strings are never parsed implicitly
```
