# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/), and this project adheres to [Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-04-05

### Added

- Recursive descent parser for the full JQL grammar (AND, OR, NOT, parentheses, ORDER BY)
- Terminal clause operators: `=`, `!=`, `<`, `>`, `<=`, `>=`, `~`, `!~`, `IN`, `NOT IN`, `IS`, `IS NOT`, `WAS`, `WAS NOT`, `WAS IN`, `WAS NOT IN`, `CHANGED`
- WAS/CHANGED predicate support: `AFTER`, `BEFORE`, `DURING`, `ON`, `BY`, `FROM`, `TO`
- Function operands (e.g. `currentUser()`, `startOfMonth("-1")`)
- Custom field syntax (`cf[10001]`)
- Quoted and unquoted string values, numbers
- AST node classes with visitor-pattern `accept` methods
- Adapter pattern for ORM integration (`Adapters::Base`)
- ActiveRecord adapter with Arel-based query building
- Configurable field mapping (simple column, or custom resolver block)
- Configurable function resolvers with runtime context
