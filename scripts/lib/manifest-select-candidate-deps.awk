function opening_quote(value, first) {
  first = substr(value, 1, 1)
  return first == "\"" || first == "'" ? first : ""
}
function normalized_ref(value, quote, ref) {
  sub(/^[[:space:]]+/, "", value)
  sub(/[[:space:]]+#.*$/, "", value)
  sub(/[[:space:]]+$/, "", value)
  quote = opening_quote(value)
  if (quote != "" && substr(value, length(value)) == quote) {
    value = substr(value, 2, length(value) - 2)
  }
  ref = canonical_ref(value)
  if (ref == "") ref = value
  sub(/^github\.com\//, "", ref)
  sub(/\.git$/, "", ref)
  return tolower(ref)
}
function ref_matches(wanted, actual) {
  return actual == wanted || index(actual, wanted "/") == 1
}
function flush_entry() {
  if (entry_pinned && ref_matches(wanted_repo, normalized_ref(entry_key))) {
    printf "%s", entry
  }
  entry = ""
  entry_key = ""
  entry_pinned = 0
}
function replace_pin(line, position, quote, structured, value, suffix, replaced) {
  value = substr(line, position + 1)
  if (!match(value, /^[0-9a-f]+/) || RLENGTH < 7 || RLENGTH > 40) return line
  suffix = substr(value, RLENGTH + 1)
  if (quote != "" && substr(suffix, 1, 1) != quote) return line
  if (substr(suffix, length(quote) + 1) !~ /^([[:space:]]+#.*|[[:space:]]*)$/) return line
  entry_pinned = 1
  replaced = structured && quote == "" ? "\"" sha "\"" : sha
  return substr(line, 1, position) replaced suffix
}
BEGIN {
  wanted_repo = normalized_ref(repo)
}
/^[^[:space:]#]/ {
  flush_entry()
  in_dependencies = ($0 ~ /^dependencies:/)
  in_apm = 0
  next
}
in_dependencies && /^  [^[:space:]#-]/ {
  flush_entry()
  in_apm = ($0 ~ /^  apm:/)
  next
}
!in_apm {
  next
}
in_apm && match($0, /^    -[[:space:]]+/) {
  entry_prefix_length = RLENGTH
  flush_entry()
  entry = $0 "\n"
  value = substr($0, entry_prefix_length + 1)
  if (value ~ /^git:[[:space:]]+/) {
    sub(/^git:[[:space:]]+/, "", value)
    entry_key = value
  } else {
    sub(/[[:space:]]+#.*$/, "", value)
    position = index(value, "#")
    if (position) {
      quote = opening_quote(value)
      entry_key = substr(value, length(quote) + 1, position - length(quote) - 1)
      entry = replace_pin($0, entry_prefix_length + position, quote, 0) "\n"
    }
  }
  next
}
in_apm && entry != "" && (/^      / || /^[[:space:]]*$/ || /^[[:space:]]*#/) {
  line = $0
  if (match(line, /^      ref:[[:space:]]+/)) {
    position = RLENGTH
    quote = opening_quote(substr(line, position + 1))
    line = replace_pin(line, position + length(quote), quote, 1)
  }
  entry = entry line "\n"
  next
}
{
  flush_entry()
}
END {
  flush_entry()
}
