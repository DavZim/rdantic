# Dates and temporal types

``` r

library(rdantic)
#> 
#> Attaching package: 'rdantic'
#> The following object is masked from 'package:graphics':
#> 
#>     frame
#> The following object is masked from 'package:base':
#> 
#>     date
```

In R a `Date` is a number with a class, and a factor is an integer with
labels. rdantic keeps them apart from plain numbers and strings.

## Dates and datetimes

`date` accepts `Date` and `datetime` accepts `POSIXct`. ISO-8601 text is
parsed, because it is unambiguous. Text that does not parse is an error,
never `NA`:

``` r

date("2024-05-17")
#> [1] "2024-05-17"
datetime("2024-05-17T09:30:00")
#> [1] "2024-05-17 09:30:00 UTC"

date("17/05/2024")
#> Error:
#> ! 1 validation problem in date
#>   <value>  expected date, got chr[1] "17/05/2024"  -- expected YYYY-MM-DD
date(19860)
#> Error:
#> ! 1 validation problem in date
#>   <value>  expected date, got num[1] 19860  -- wrap it explicitly: as.Date()
num(Sys.Date())
#> Error:
#> ! 1 validation problem in num
#>   <value>  expected num, got date[1] "2026-12-14"  -- a <Date> is never silently unclassed
```

For other input formats or more complex temporal values, define a custom
type with
[`type_from()`](https://davzim.github.io/rdantic/reference/type_from.md)
or
[`new_type()`](https://davzim.github.io/rdantic/reference/new_type.md).
See [Types in
depth](https://davzim.github.io/rdantic/articles/types-in-depth.md) and
[Extending
rdantic](https://davzim.github.io/rdantic/articles/extending-rdantic.md).

Like any type, they take a length and can be nested in structs, unions
and containers:

``` r

date[1]
#> <type> date[1]
parse_as(date, c("2024-01-01", "2024-06-30"))
#> [1] "2024-01-01" "2024-06-30"
```

## Factors

`fct(...)` accepts a factor with exactly these levels, and turns
character input into one when all values are valid levels:

``` r

size <- fct("low", "mid", "high")
size("mid")
#> [1] mid
#> Levels: low mid high
levels(size(c("high", "low")))
#> [1] "low"  "mid"  "high"
size("enormous")
#> Error:
#> ! 1 validation problem in fct("low", "mid", "high")
#>   <value>  expected fct("low", "mid", "high"), got chr[1] "enormous"  -- levels are low, mid, high
```

[`fct()`](https://davzim.github.io/rdantic/reference/fct.md) without
levels accepts any factor and converts nothing.

Use [`one_of()`](https://davzim.github.io/rdantic/reference/one_of.md)
if you want a plain string back, and
[`fct()`](https://davzim.github.io/rdantic/reference/fct.md) if you want
a factor.

## Missing values

[`no_na()`](https://davzim.github.io/rdantic/reference/no_na.md) works
with any type:

``` r

no_na(date)(as.Date(c("2024-01-01", NA)))
#> Error:
#> ! 1 validation problem in no_na(date)
#>   <value>  expected no_na(date), got date[2]  -- contains NA
```
