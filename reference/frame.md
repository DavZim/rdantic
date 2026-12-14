# Create a data frame type

Validates each declared column as a vector. When parsing JSON, an array
of objects is converted to a data frame.

## Usage

``` r
frame(..., .extra = c("ignore", "forbid"))
```

## Arguments

- ...:

  Named columns and their types.

- .extra:

  Whether undeclared columns are ignored or rejected.

## Value

A type.

## See also

[`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md)

## Examples

``` r
# data.frame with typed columns
roster <- frame(id = int, name = chr)
roster(data.frame(id = 1, name = "Ada"))
#>   id name
#> 1  1  Ada
try(roster(data.frame(id = 1)))
#> Error : 1 validation problem in frame(id, name)
#>   $name  expected chr, got <missing column>
try(roster(data.frame(id = 1, name = 2)))
#> Error : 1 validation problem in frame(id, name)
#>   $name  expected chr, got num[1] 2

# whole numbers become integers, column order does not matter
str(roster(data.frame(name = "Ada", id = 1)))
#> 'data.frame':    1 obs. of  2 variables:
#>  $ name: chr "Ada"
#>  $ id  : int 1

# empty data.frames are valid, every bad column is reported
roster(data.frame(id = integer(), name = character()))
#> [1] id   name
#> <0 rows> (or 0-length row.names)
try(roster(data.frame(id = "a", name = 2)))
#> Error : 2 validation problems in frame(id, name)
#>   $id    expected int, got chr[1] "a"  -- strings are never parsed implicitly
#>   $name  expected chr, got num[1] 2

# the input must be a data.frame
try(roster(list(id = 1, name = "Ada")))
#> Error : 1 validation problem in frame(id, name)
#>   <value>  expected frame(id, name), got list[2]

# columns can have rules
ids <- frame(id = int[. > 0], name = chr)
try(ids(data.frame(id = c(1, 0), name = c("Ada", "Bob"))))
#> Error : 1 validation problem in frame(id, name)
#>   $id  expected int[. > 0], got num[2]  -- fails at element 2

# JSON rows become a data.frame
from_json(roster, '[{"id": 1, "name": "Ada"}]')
#>   id name
#> 1  1  Ada
try(from_json(roster, '[{"id": 1}]'))
#> Error : 1 validation problem in frame(id, name)
#>   $name  expected chr, got <missing in row 1>

# undeclared columns are kept, or rejected with .extra = "forbid"
extra <- data.frame(id = 1, name = "Ada", job = "Engineer")
roster(extra)
#>   id name      job
#> 1  1  Ada Engineer
strict <- frame(id = int, name = chr, .extra = "forbid")
try(strict(extra))
#> Error : 1 validation problem in frame(id, name)
#>   $job  expected <no such column>, got chr[1] "Engineer"

# a rule on the whole frame can compare columns
pay <- frame(gross = num, net = num)[all(.$net <= .$gross)]
pay(data.frame(gross = 100, net = 80))
#>   gross net
#> 1   100  80
try(pay(data.frame(gross = c(100, 50), net = c(80, 90))))
#> Error : 1 validation problem in frame(gross, net)[all(.$net <= .$gross)]
#>   <value>  expected frame(gross, net)[all(.$net <= .$gross)], got data.frame[2 x 2]  -- `.$net <= .$gross` fails at row 2
```
