# Using rdantic with ellmer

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
library(ellmer)
```

ellmer asks a model for structured output using a type like
[`type_object()`](https://ellmer.tidyverse.org/reference/type_boolean.html).
[`to_ellmer_type()`](https://davzim.github.io/rdantic/reference/to_ellmer_type.md)
builds that type from an rdantic struct. You then validate the answer
with the same struct. The examples below assume `chat` is an ellmer chat
object (outputs are pre-recorded, not run when the vignette is built).

## From struct to ellmer type

``` r

AgeName <- struct(
  .name = "AgeName",
  .description = "A person's age and name",
  age  = int[1][. > 0] | NULL,
  name = (chr[1] | NULL) %doc% "First name, written in FuNnY cApTiOn"
)
```

`%doc%` adds a description the model reads. To separate the description
from the rule, you can use
[`describe()`](https://davzim.github.io/rdantic/reference/describe.md)
on an existing struct, see also the section “Descriptions in depth”
below. Here it asks for an odd spelling, so you can see that the model
follows it:

``` r

answer <- chat$chat_structured(
  "My name is Bob and I'm 30 years old",
  type = to_ellmer_type(AgeName)
)
answer
#> $age
#> [1] 30
#>
#> $name
#> [1] "bOb"
```

The answer is a plain list.
[`from_list()`](https://davzim.github.io/rdantic/reference/from_list.md)
checks it against the struct:

``` r

from_list(AgeName, answer)
#> <AgeName>
#>   age  : 30L
#>   name : "bOb"
```

The model only sees the type and a short note about the rule. rdantic
enforces `age > 0` when you validate. With a text that breaks the rule:

``` r

answer <- chat$chat_structured(
  "My name is Alice and I'm -5 years old",
  type = to_ellmer_type(AgeName)
)
answer
#> $age
#> [1] -5
#>
#> $name
#> [1] "aLiCe"

# Note this is an LLM answer, the model can also return age as NULL
# therefore your results might vary from this!
from_list(AgeName, answer)
#> Error: 1 validation problem in AgeName
#>   $age  expected int[1][. > 0] | NULL, got int[1] -5L
```

[`to_ellmer_type()`](https://davzim.github.io/rdantic/reference/to_ellmer_type.md)
takes a struct or an existing
[`schema()`](https://davzim.github.io/rdantic/reference/schema.md) and
converts it to the schema required by ellmer. It is a shortcut for:

``` r

AgeName |>
  schema() |>
  to_json() |>
  ellmer::type_from_schema()
```

It is a good idea to understand how the LLM sees the type and its
constraints.

``` r

AgeName |>
  to_ellmer_type()
#> <ellmer::TypeJsonSchema>
#>  @ description: NULL
#>  @ required   : logi TRUE
#>  @ json       : List of 6
#>  .. $ type                : chr "object"
#>  .. $ title               : chr "AgeName"
#>  .. $ description         : chr "A person's age and name"
#>  .. $ properties          :List of 2
#>  ..  ..$ age :List of 1
#>  ..  .. ..$ anyOf:List of 2
#>  ..  .. .. ..$ :List of 2
#>  ..  .. .. .. ..$ type       : chr "integer"
#>  ..  .. .. .. ..$ description: chr "satisfies . > 0"
#>  ..  .. .. ..$ :List of 1
#>  ..  .. .. .. ..$ type: chr "null"
#>  ..  ..$ name:List of 2
#>  ..  .. ..$ type       :List of 2
#>  ..  .. .. ..$ : chr "string"
#>  ..  .. .. ..$ : chr "null"
#>  ..  .. ..$ description: chr "First name, written in FuNnY cApTiOn"
#>  .. $ required            :List of 2
#>  ..  ..$ : chr "age"
#>  ..  ..$ : chr "name"
#>  .. $ additionalProperties: logi FALSE
```

## Descriptions in depth

Descriptions are the only free text the model gets about a field, next
to its name and type. There are two ways to set them, and both end up in
the same place.

- [`desc()`](https://davzim.github.io/rdantic/reference/desc.md) (or
  `%doc%`) describes one type, so use it while you define the struct.
  Best for short descriptions.
- [`describe()`](https://davzim.github.io/rdantic/reference/describe.md)
  describes the fields of a finished struct, all at once, best for
  longer descriptions or when you want to separate the description from
  the rule.

``` r

Address <- struct("Address", city = chr[1], zip = chr[1])

# one type at a time, while defining
Address1 <- struct(
  "Address",
  .description = "A postal address",
  city = desc(chr[1], "City, in capital LETTERS"),
  zip  = chr[1] %doc% "ZIP code use '---' when unknown"
)

# all at once, on an existing struct
Address2 <- Address |>
  describe(
    . = "A postal address",
    city = "City, in capital LETTERS",
    zip = "ZIP code use '---' when unknown"
  )

all.equal(Address1, Address2)
#> [1] TRUE
Address1
#> <struct> Address -- A postal address
#>   city : chr[1]  -- City, in capital LETTERS
#>   zip  : chr[1]  -- ZIP code use '---' when unknown
Address2
#> <struct> Address -- A postal address
#>   city : chr[1]  -- City, in capital LETTERS
#>   zip  : chr[1]  -- ZIP code use '---' when unknown
```

[`describe()`](https://davzim.github.io/rdantic/reference/describe.md)
returns a new struct, the original stays as it was. The `.` argument is
the description of the struct itself. An unknown field name is an error:

``` r

Address
#> <struct> Address
#>   city : chr[1]
#>   zip  : chr[1]
describe(Address, town = "City")
#> Error in `describe()`:
#> ! unknown field description: town
```

Both show up in the schema, and so in what the model sees:

``` r

schema(Address2)$description
#> [1] "A postal address"
schema(Address2)$properties$city$description
#> [1] "City, in capital LETTERS"

S7::prop(to_ellmer_type(Address2), "json")$properties$city$description
#> [1] "City, in capital LETTERS"
```

Descriptions work on nested structs and containers. The description
belongs to the field, not to the nested struct:

``` r

Person <- struct("Person", home = Address, past = list_of(Address)) |>
  describe(
    home = "Where the person lives now",
    past = "Earlier addresses, newest first"
  )
Person
#> <struct> Person
#>   home : Address  -- Where the person lives now
#>   past : list_of(Address)  -- Earlier addresses, newest first

schema(Person)$properties$home$description
#> [1] "Where the person lives now"
schema(Address)$description
#> NULL
```

Two things to know. A description replaces the short note rdantic adds
for a rule, so the model does not see `age > 0` unless you write it.
[`from_list()`](https://davzim.github.io/rdantic/reference/from_list.md)
checks the rule either way:

``` r

schema(int[1][. > 0])$description
#> [1] "satisfies . > 0"
schema(desc(int[1][. > 0], "Age in years"))$description
#> [1] "Age in years"
schema(desc(int[1][. > 0], "Age in years, above 0"))$description
#> [1] "Age in years, above 0"
```

Put [`desc()`](https://davzim.github.io/rdantic/reference/desc.md) last.
A rule added after it keeps your text and drops the rule note, and
`| NULL` after it moves the description inside the union’s `anyOf`. With
`|`, wrap the type in parentheses first, as in the example at the top:
`(chr[1] | NULL) %doc% "..."`.

See [`?desc`](https://davzim.github.io/rdantic/reference/desc.md) and
[`?describe`](https://davzim.github.io/rdantic/reference/describe.md).

## Required and nullable

In rdantic a field can be left out if it accepts `NULL`. The LLM
provider (and by extension ellmer’s structured output) needs every
property in the schema’s `required` list.
[`to_ellmer_type()`](https://davzim.github.io/rdantic/reference/to_ellmer_type.md)
makes all properties required but still allows `null`, so the model
returns every key and uses `null` for missing values. Your struct is not
changed:

``` r

schema(AgeName)$required
#> list()

# note ellmer uses S7 for its schema representation
converted <- S7::prop(to_ellmer_type(AgeName), "json")
converted$required
#> [[1]]
#> [1] "age"
#> 
#> [[2]]
#> [1] "name"
converted$properties$age$type
#> NULL
```

This also applies to nested structs and lists of structs:

``` r

Address <- struct("Address", city = chr[1] | NULL, country = chr[1] | NULL)
Person  <- struct("Person",
  name               = chr[1] | NULL,
  address            = Address | NULL,
  previous_addresses = list_of(Address)
)

converted <- S7::prop(to_ellmer_type(Person), "json")
converted$properties$address$anyOf[[1]]$required
#> [[1]]
#> [1] "city"
#> 
#> [[2]]
#> [1] "country"
converted$properties$previous_addresses$items$required
#> [[1]]
#> [1] "city"
#> 
#> [[2]]
#> [1] "country"
```

``` r

answer <- chat$chat_structured(
  "Bob lives in Paris and previously lived in Berlin",
  type = to_ellmer_type(Person)
)
answer |> str()
#> List of 3
#>  $ name              : chr "Bob"
#>  $ address           :List of 2
#>  ..$ city   : chr "Paris"
#>  ..$ country: NULL
#>  $ previous_addresses:List of 1
#>  ..$ :List of 2
#>  .. ..$ city   : chr "Berlin"
#>  .. ..$ country: NULL

from_list(Person, answer)
#> <Person>
#>   name               : "Bob"
#>   address            : <Address>
#>   previous_addresses : <list of 1>
```

## Validate the answer

`chat_structured()` returns a list by default, use
[`from_list()`](https://davzim.github.io/rdantic/reference/from_list.md).
With `convert = FALSE` it returns JSON text, use
[`from_json()`](https://davzim.github.io/rdantic/reference/from_json.md):

``` r

from_list(Person, list(
  name = "Bob",
  address = list(city = "Paris", country = "France"),
  previous_addresses = list(list(city = "Berlin", country = "Germany"))
))$address$city
#> [1] "Paris"

from_json(Person, '{
  "name": "Bob",
  "address": {"city": "Paris", "country": "France"},
  "previous_addresses": []
}')$name
#> [1] "Bob"
```
