# stale-gems-tools

[![Test](https://github.com/naofumi-fujii/stale-gems/actions/workflows/test.yml/badge.svg)](https://github.com/naofumi-fujii/stale-gems/actions/workflows/test.yml)

CLI tool to check last update dates of gems in your Gemfile.

## Installation

```bash
gem install stale-gems
```

## Usage

Run in a directory containing `Gemfile.lock`:

```bash
stale-gems
```

### Options

```
-f, --format FORMAT    Output format (table, csv)
-v, --version          Show version
-h, --help             Show help
```

### Examples

```bash
# Table output (default)
stale-gems

# CSV output
stale-gems --format csv

# Save to file
stale-gems --format csv > gems.csv
```

## Output

The tool displays:
- **Gem Name**: Name of the gem
- **Version**: Currently installed version
- **Source**: `direct` (in Gemfile) or `dependency` (transitive)
- **Last Updated**: Date of the latest version release on RubyGems
- **URL**: Link to the gem's RubyGems page

Results are sorted by last updated date (oldest first).

### Example Output

```
Gem Name                       Version         Source       Last Updated URL
------------------------------------------------------------------------------------------------------------------------
rainbow                        3.1.1           dependency   2022-01-11   https://rubygems.org/gems/rainbow
ruby-progressbar               1.13.0          dependency   2023-03-04   https://rubygems.org/gems/ruby-progressbar
lint_roller                    1.1.0           dependency   2023-07-07   https://rubygems.org/gems/lint_roller
racc                           1.8.1           dependency   2024-07-30   https://rubygems.org/gems/racc
ast                            2.4.3           dependency   2025-03-19   https://rubygems.org/gems/ast
rake                           13.3.1          direct       2025-10-29   https://rubygems.org/gems/rake
rubocop                        1.84.1          direct       2026-02-02   https://rubygems.org/gems/rubocop
```

## License

MIT
