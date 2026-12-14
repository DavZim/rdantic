# JSON and schemas

``` r

library(rdantic)   # the JSON helpers also need jsonlite (in Suggests only)
#> 
#> Attaching package: 'rdantic'
#> The following object is masked from 'package:graphics':
#> 
#>     frame
#> The following object is masked from 'package:base':
#> 
#>     date
```

One declaration gives you a JSON writer, a JSON parser and a JSON
Schema, so they can’t disagree. This vignette uses the following struct:

``` r

User <- struct("User",
  id   = int[1][. > 0],
  name = chr[1],
  role = one_of("admin", "user") %default% "user",
  tags = chr %default% character()
)
```

## Write JSON

[`to_json()`](https://davzim.github.io/rdantic/reference/to_json.md)
writes a field declared `[1]` as a scalar and any other vector as an
array, even with one element:

``` r

to_json(User(id = 3, name = "Grace", tags = "cobol"))
#> {
#>   "id": 3,
#>   "name": "Grace",
#>   "role": "user",
#>   "tags": ["cobol"]
#> }
```

## Read JSON

[`from_json()`](https://davzim.github.io/rdantic/reference/from_json.md)
parses and validates in one step. Arrays of scalars become vectors, and
arrays of objects become data frames, if the type asks for that.

``` r

from_json(User, '{"id": 1, "name": "Ada"}')
#> <User>
#>   id   : 1L
#>   name : "Ada"
#>   role : "user"
#>   tags : character(0)
from_json(User, '{"id": -1, "name": "Ada"}')
#> Error:
#> ! 1 validation problem in User
#>   $id  expected int[1][. > 0], got int[1] -1L

# Arrays of scalars become vectors
from_json(User, '{"id": 1.5, "name": ["a", "b"]}')
#> Error:
#> ! 2 validation problems in User
#>   $id    expected int[1][. > 0], got num[1] 1.5  -- not a whole number
#>   $name  expected chr[1], got list[2]  -- length is 2, not 1
```

An array of objects becomes a data frame when the type is a
[`frame()`](https://davzim.github.io/rdantic/reference/frame.md):

``` r

scores <- frame(name = chr, points = int)

df <- from_json(scores, '[{"name": "Ada", "points": 10}, {"name": "Bob", "points": 7}]')
df
#>   name points
#> 1  Ada     10
#> 2  Bob      7
str(df)
#> 'data.frame':    2 obs. of  2 variables:
#>  $ name  : chr  "Ada" "Bob"
#>  $ points: int  10 7

# a column with a bad value is reported by name
from_json(scores, '[{"name": "Ada", "points": 10}, {"name": "Bob", "points": "many"}]')
#> Error:
#> ! 1 validation problem in frame(name, points)
#>   $points  expected int, got chr[2]  -- strings are never parsed implicitly

# a missing key is an error, an empty array is an empty data frame
from_json(scores, '[{"name": "Ada"}]')
#> Error:
#> ! 1 validation problem in frame(name, points)
#>   $points  expected int, got <missing in row 1>
from_json(scores, "[]")
#> [1] name   points
#> <0 rows> (or 0-length row.names)
```

[`to_json()`](https://davzim.github.io/rdantic/reference/to_json.md)
writes a data frame back as an array of row objects:

``` r

to_json(df, pretty = FALSE)
#> [{"name":"Ada","points":10},{"name":"Bob","points":7}]
```

Writing and reading again gives back the same value:

``` r

grace <- User(id = 3, name = "Grace", tags = "cobol")
identical(from_json(User, to_json(grace)), grace)
#> [1] TRUE
```

## JSON Schema

[`schema()`](https://davzim.github.io/rdantic/reference/schema.md)
returns the JSON Schema as a list.
[`to_json()`](https://davzim.github.io/rdantic/reference/to_json.md)
turns it into JSON text:

``` r

to_json(schema(User))
#> {
#>   "type": "object",
#>   "title": "User",
#>   "properties": {
#>     "id": {
#>       "type": "integer",
#>       "description": "satisfies . > 0"
#>     },
#>     "name": {
#>       "type": "string"
#>     },
#>     "role": {
#>       "enum": [
#>         "admin",
#>         "user"
#>       ]
#>     },
#>     "tags": {
#>       "type": "array",
#>       "items": {
#>         "type": "string"
#>       }
#>     }
#>   },
#>   "required": [
#>     "id",
#>     "name"
#>   ],
#>   "additionalProperties": false
#> }
```

The schema describes what
[`to_json()`](https://davzim.github.io/rdantic/reference/to_json.md)
writes. For example
[`map_of()`](https://davzim.github.io/rdantic/reference/map_of.md) is an
object, and
[`frame()`](https://davzim.github.io/rdantic/reference/frame.md) is an
array of row objects:

``` r

Cell <- struct("Cell", rows = frame(id = int), tags = map_of(chr[1]))
to_json(Cell(rows = data.frame(id = 1:2), tags = list(a = "x")), pretty = FALSE)
#> {"rows":[{"id":1},{"id":2}],"tags":{"a":"x"}}
```

## Descriptions

Descriptions go into the schema, which is what a model reads. `%doc%`
(or [`desc()`](https://davzim.github.io/rdantic/reference/desc.md))
describes a field, and `.description` describes the struct:

``` r

Contact <- struct("Contact",
  .description = "A single contact.",
  name  = chr[1] %doc% "Full name.",
  email = opt(chr[1]) %doc% "Email address, or null if unknown.",
  age = int[1][. > 0][. < 130]
)

to_json(schema(Contact))
#> {
#>   "type": "object",
#>   "title": "Contact",
#>   "description": "A single contact.",
#>   "properties": {
#>     "name": {
#>       "type": "string",
#>       "description": "Full name."
#>     },
#>     "email": {
#>       "type": ["string", "null"],
#>       "description": "Email address, or null if unknown."
#>     },
#>     "age": {
#>       "type": "integer",
#>       "description": "satisfies . > 0 and . < 130"
#>     }
#>   },
#>   "required": [
#>     "name",
#>     "age"
#>   ],
#>   "additionalProperties": false
#> }
```

`%doc%` must come last in a chain, after `[ ]`, `|` and `%default%`:

``` r

# note that `%doc%` overrides the automatically generated description from the
# type constraints (eg 'satisfies . > 0' is overridden by the `%doc%` text)
age <- int[1][. > 0] %doc% "Age in years."
schema(age)$description
#> [1] "Age in years."
```

For long texts, declare the struct first and add descriptions with
[`describe()`](https://davzim.github.io/rdantic/reference/describe.md).
The `.` argument is for the struct, other arguments are field names.
Blank edge lines and shared indentation are removed, so raw strings can
follow your code’s indentation:

``` r

Profile <- struct(
  "Profile",
  id = int[1],
  role = one_of("admin", "user")
) |>
  describe(
    . = "A user profile.",
    id = r"(
      Stable id of the user.
      Never reused after deletion.
    )",
    role = "Permission level."
  )

schema(Profile)$properties$id$description
#> [1] "Stable id of the user.\nNever reused after deletion."
```

## Structured output from a model

Send the schema as the response format, then check the reply:

``` r

Extraction <- struct("Extraction",
  name = chr[1],
  age  = int[1][. > 0],
  tags = list_of(chr[1])
)
# send this to the model, if you use ellmer, use `to_ellmer_type(Extraction)`
to_json(schema(Extraction))
#> {
#>   "type": "object",
#>   "title": "Extraction",
#>   "properties": {
#>     "name": {
#>       "type": "string"
#>     },
#>     "age": {
#>       "type": "integer",
#>       "description": "satisfies . > 0"
#>     },
#>     "tags": {
#>       "type": "array",
#>       "items": {
#>         "type": "string"
#>       }
#>     }
#>   },
#>   "required": [
#>     "name",
#>     "age",
#>     "tags"
#>   ],
#>   "additionalProperties": false
#> }

reply <- '{"name": "Ada", "age": -1, "tags": ["r", "stats"]}'
from_json(Extraction, reply)  # catches a reply that ignores the schema
#> Error:
#> ! 1 validation problem in Extraction
#>   $age  expected int[1][. > 0], got int[1] -1L
```

With ellmer, see
[`vignette("ellmer")`](https://davzim.github.io/rdantic/articles/ellmer.md).
