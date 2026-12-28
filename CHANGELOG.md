[English](CHANGELOG.md) | [Português (Brasil)](CHANGELOG.pt-BR.md)

Unreleased
------
#### Changes
* Documentation in English, with Brazilian Portuguese versions; added `@moduledoc`, `@doc` and `@spec`; README rewritten.
* `mix docs` configured.
* Claude Skill in `skills/skeleton-query-lib`, included in the package.
* Development environment updated (Elixir 1.20, OTP 29, PostgreSQL 18 and dependencies). No behaviour or API changes.

#### Warning
* The API on the `master` branch (`compose/3`, `end_query/2`, the `:allow` and `:deny` options) differs from the API of version 1.5.0 published on Hex (`filter_by/3`, `sort_by/3`), even though the version number is the same.

1.5.0
------
#### Changes
* Added start query options

1.4.0
------
#### Changes
* Changed query matching.

1.3.0
------
#### Changes
* Implements new function build_query to be used with pagination, for example.

1.2.0
------
#### Changes
* Removed unused code
* Simplified query service

1.0.0
------
#### Changes
* First release.