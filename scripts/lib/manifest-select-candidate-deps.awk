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
function structured_line(line, prefix_length, value, position, colon, key, quote) {
  value = substr(line, prefix_length + 1)
  if (!match(value, /^[[:alnum:]_-]+:([[:space:]]+|$)/)) return line
  position = prefix_length + RLENGTH
  colon = index(value, ":")
  key = substr(value, 1, colon - 1)
  if (key == "git") {
    entry_key = substr(line, position + 1)
  } else if (key == "ref") {
    quote = opening_quote(substr(line, position + 1))
    line = replace_pin(line, position + length(quote), quote, 1)
  }
  return line
}
function flush_entry() {
  if (entry_pinned && ref_matches(wanted_repo, normalized_ref(entry_key))) {
    printf "%s", entry
  }
  entry = ""
  entry_key = ""
  entry_pinned = 0
  entry_structured = 0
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
  value = substr($0, entry_prefix_length + 1)
  entry_structured = (value ~ /^[[:alnum:]_-]+:([[:space:]]|$)/)
  if (entry_structured) {
    entry = structured_line($0, entry_prefix_length) "\n"
  } else {
    entry = $0 "\n"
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
  if (entry_structured && match(line, /^ +/) && RLENGTH == entry_prefix_length) {
    line = structured_line(line, entry_prefix_length)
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
