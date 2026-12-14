# Define a struct type

A struct is a type and a constructor. Its instances are named lists, and
a plain list can be parsed into one.

## Usage

``` r
struct(
  .name,
  ...,
  .description = NULL,
  .parents = character(),
  .extra = c("ignore", "forbid")
)
```

## Arguments

- .name:

  A single name for the struct.

- ...:

  Named fields and their types.

- .description:

  The JSON Schema description, or `NULL`.

- .parents:

  Parent names, set by
  [`extend()`](https://davzim.github.io/rdantic/reference/extend.md).

- .extra:

  `ignore` drops unknown list fields; `forbid` rejects them.

## Value

A constructor of class `typed_struct`, also usable as a type.

## Details

Redefining a struct with different fields warns only if an earlier
[`ref()`](https://davzim.github.io/rdantic/reference/ref.md) had to find
it by name in the session-wide lookup. Values and refs made earlier keep
the old definition. Plain use of structs, nesting,
[`extend()`](https://davzim.github.io/rdantic/reference/extend.md) and
S7 conversion never warns.

## See also

[`extend()`](https://davzim.github.io/rdantic/reference/extend.md),
[`partial()`](https://davzim.github.io/rdantic/reference/partial.md),
[`list_of()`](https://davzim.github.io/rdantic/reference/list_of.md),
[`fields()`](https://davzim.github.io/rdantic/reference/fields.md)

## Examples

``` r
# define a struct: the printed form lists the fields and defaults
Account <- struct(
  "Account",
  id = int[1],
  credit = num[1] %default% 0,
  .description = "A customer account."
)
Account
#> <struct> Account -- A customer account.
#>   id     : int[1]
#>   credit : num[1] = 0
fields(Account)
#> [1] "id"     "credit"

# an instance is a classed named list, missing fields use their default
a <- Account(id = 1)
a$credit
#> [1] 0
a[["id"]]
#> [1] 1
class(a)
#> [1] "Account"        "typed_instance"
to_list(a)
#> $id
#> [1] 1
#> 
#> $credit
#> [1] 0
#> 

# fields are checked on creation
try(Account(id = "bad"))
#> Error : 1 validation problem in Account
#>   $id  expected int[1], got chr[1] "bad"  -- strings are never parsed implicitly
try(Account(credit = 1))
#> Error : 1 validation problem in Account
#>   $id  expected int[1], got <missing>

# and on assignment
a$credit <- 5
try(a$id <- "bad")
#> Error : 1 validation problem in Account
#>   $id  expected int[1], got chr[1] "bad"  -- strings are never parsed implicitly

# a plain list is parsed into a struct, unknown keys are ignored
from_list(Account, list(id = 2, extra = TRUE))
#> <Account>
#>   id     : 2L
#>   credit : 0
#> 

# .extra = "forbid" rejects them
Strict <- struct("Strict", id = int[1], .extra = "forbid")
try(from_list(Strict, list(id = 2, extra = TRUE)))
#> Error : 1 validation problem in Strict
#>   $extra  expected <no such field>, got lgl[1] TRUE

# structs nest, the path shows where a problem is
Pin <- struct("Pin", lat = num[1], lon = num[1])
Trip <- struct("Trip", label = chr[1], stops = list_of(Pin))
Trip(label = "commute", stops = list(list(lat = 52.5, lon = 13.4)))
#> <Trip>
#>   label : "commute"
#>   stops : <list of 1>
#>       [[1]] : <Pin>
#>           lat : 52.5
#>           lon : 13.4
#> 
try(Trip(label = "commute", stops = list(list(lat = "north", lon = 13.4))))
#> Error : 1 validation problem in Trip
#>   $stops[[1]]$lat  expected num[1], got chr[1] "north"  -- strings are never parsed implicitly

# errors are conditions of class typed_error, with details in $problems
err <- tryCatch(Pin(lat = "a", lon = 1), typed_error = identity)
class(err)
#> [1] "typed_error" "error"       "condition"  
err$problems[[1]]$path
#> [1] "$lat"

# if wrong input is routine, don't catch errors
res <- try_parse(Pin, list(lat = 1, lon = "x"))
res$ok
#> [1] FALSE
res$problems[[1]]$path
#> [1] "$lon"
is_valid(Pin, list(lat = 1, lon = 2))
#> [1] TRUE

# the description and types end up in the JSON Schema
to_json(schema(Account))
#> {
#>   "type": "object",
#>   "title": "Account",
#>   "description": "A customer account.",
#>   "properties": {
#>     "id": {
#>       "type": "integer"
#>     },
#>     "credit": {
#>       "type": "number"
#>     }
#>   },
#>   "required": [
#>     "id"
#>   ],
#>   "additionalProperties": false
#> } 
```
