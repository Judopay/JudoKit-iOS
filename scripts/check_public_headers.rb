#!/usr/bin/env ruby
# frozen_string_literal: true

#
# Checks that every record of "which headers are public" agrees with the umbrella header.
#
# The umbrella (Source/JudoKit_iOS.h) is the source of truth. A header is public if and only if
# the umbrella reaches it, directly or through other public headers. This script fails when:
#
#   - Source/include/ (what SPM exposes to clients) is not exactly that set,
#   - a public header imports an internal header,
#   - a header under Source/ has no symlink, or has one in both include/ and PrivateHeaders/,
#   - a symlink is broken, or Source/include/create_symlinks.sh would not recreate both folders,
#   - JudoKit_iOS.xcodeproj does not mark exactly that set Public (Carthage / xcframework builds),
#     marks any header Private, or leaves a header out of the framework's Headers build phase,
#   - a public header names a type that is declared only in an internal header.
#
# Usage: scripts/check_public_headers.rb

require "find"
require "pathname"

ROOT = Pathname.new(__dir__).parent.realpath
SOURCE = ROOT / "Source"
INCLUDE = SOURCE / "include"
PRIVATE = SOURCE / "PrivateHeaders"
UMBRELLA = "JudoKit_iOS.h"
PBXPROJ = ROOT / "JudoKit_iOS.xcodeproj" / "project.pbxproj"
SYMLINK_SCRIPT = INCLUDE / "create_symlinks.sh"

IMPORT = %r{^\s*#\s*(?:import|include)\s*[<"](?:JudoKit_iOS/)?([^">/]+\.h)[">]}

DECLARATIONS = [
  /^@(?:interface|protocol)[ \t]+(\w+)[ \t]*(?::|<|$)/,
  /NS_(?:ENUM|OPTIONS|CLOSED_ENUM|TYPED_ENUM)\s*\(\s*\w+\s*,\s*(\w+)\s*\)/,
  /^typedef[^\n;{]*?\b(\w+)\s*;/,
  /^typedef[^\n]*\(\s*\^\s*(\w+)\s*\)/
].freeze

def log(level, message)
  puts "[#{File.basename($PROGRAM_NAME)}] [#{level}] #{message}"
end

def headers_in(folder)
  folder.children.map { |child| child.basename.to_s }.select { |name| name.end_with?(".h") }.sort
end

def strip_comments(text)
  text.gsub(%r{//[^\n]*|/\*.*?\*/}m, "")
end

def relative(path)
  Pathname.new(path).relative_path_from(ROOT).to_s
end

log("INFO", "Checking that public headers agree with the umbrella header ...")

errors = []

public_links = headers_in(INCLUDE)
private_links = headers_in(PRIVATE)
public_set = public_links.to_set
private_set = private_links.to_set

path_of = ->(name) { (public_set.include?(name) ? INCLUDE : PRIVATE) / name }

# 1. include/ must be exactly the set of headers the umbrella reaches. Every later check uses
#    this set, not the folder a header happens to sit in.
reached = Set.new
if public_set.include?(UMBRELLA)
  stack = [UMBRELLA]
  until stack.empty?
    name = stack.pop
    next unless reached.add?(name)

    strip_comments(path_of.call(name).read).scan(IMPORT).flatten.each do |imported|
      if public_set.include?(imported)
        stack.push(imported)
      elsif private_set.include?(imported)
        errors << "Public header #{name} imports internal header #{imported}. " \
          "Clients cannot see it: make it public or stop importing it."
      end
      # Anything else is a system or dependency header.
    end
  end

  (public_set - reached).sort.each do |name|
    errors << "Source/include/#{name} is not reachable from #{UMBRELLA}. " \
      "Move its symlink to Source/PrivateHeaders/, or import it from the umbrella."
  end
else
  errors << "Source/include/#{UMBRELLA} is missing: SPM cannot build the module without it."
end

public_api = reached
internal_api = (public_set | private_set) - reached

# 2. Symlinks: one per header, in exactly one folder, all resolving.
(public_set & private_set).sort.each do |name|
  errors << "#{name} has a symlink in both Source/include/ and Source/PrivateHeaders/."
end

linked = Set.new
[[INCLUDE, public_links], [PRIVATE, private_links]].each do |folder, names|
  names.each do |name|
    path = folder / name
    if !path.symlink?
      errors << "#{relative(path)} is not a symlink. Put the header with its sources and link to it."
    elsif !path.exist?
      errors << "#{relative(path)} is a broken symlink (-> #{path.readlink})."
    else
      linked << path.realpath.to_s
    end
  end
end

skip = [INCLUDE.realpath.to_s, PRIVATE.realpath.to_s]
Find.find(SOURCE.to_s) do |path|
  if File.directory?(path) && skip.include?(File.realpath(path))
    Find.prune
  elsif path.end_with?(".h") && File.file?(path) && !linked.include?(File.realpath(path))
    errors << "#{relative(path)} has no symlink. Add one to Source/PrivateHeaders/ " \
      "(or Source/include/ if the umbrella imports it)."
  end
end

# 3. create_symlinks.sh must recreate both folders exactly.
expected = {}
[[INCLUDE, public_links], [PRIVATE, private_links]].each do |folder, names|
  names.each do |name|
    path = folder / name
    expected[path.relative_path_from(INCLUDE).to_s] = path.readlink.to_s if path.symlink?
  end
end

scripted = {}
SYMLINK_SCRIPT.each_line do |line|
  parts = line.split
  next unless parts.first(3) == %w[ln -s -f] && parts.length == 5

  link = Pathname.new(parts[4]).cleanpath.to_s
  errors << "create_symlinks.sh creates #{link} more than once." if scripted.key?(link)
  scripted[link] = parts[3]
end

(expected.keys | scripted.keys).sort.each do |link|
  if !scripted.key?(link)
    errors << "create_symlinks.sh does not create #{link} (-> #{expected[link]})."
  elsif !expected.key?(link)
    errors << "create_symlinks.sh creates #{link}, which is not in the repository."
  elsif scripted[link] != expected[link]
    errors << "create_symlinks.sh points #{link} at #{scripted[link]}, the repository at #{expected[link]}."
  end
end

# 4. The Xcode project must agree: Public == include/, nothing Private, nothing left out.
project = PBXPROJ.read
target = project.match(Regexp.new(
  'isa = PBXNativeTarget;\s*buildConfigurationList = \w+[^;]*;\s*buildPhases = \((.*?)\);' \
  '.*?name = JudoKit_iOS;.*?productType = "com\.apple\.product-type\.framework";',
  Regexp::MULTILINE
))
phase_ids = target ? target[1].scan(%r{(\w{24}) /\* Headers \*/}).flatten : []

if phase_ids.length == 1
  phase = project.match(%r{#{Regexp.escape(phase_ids.first)} /\* Headers \*/ = \{.*?files = \((.*?)\);}m)

  build_files = {}
  project.scan(%r{^\t\t(\w{24}) /\* (\S+\.h) in Headers \*/ = \{([^\n]*)\};$}) do |id, name, settings|
    attributes = settings[/ATTRIBUTES = \(([^)]*)\)/, 1].to_s.tr(",", " ").split
    visibility = if attributes.include?("Public")
      "Public"
    elsif attributes.include?("Private")
      "Private"
    else
      "Project"
    end
    build_files[id] = [name, visibility]
  end

  visibility_of = {}
  phase[1].scan(%r{(\w{24}) /\*}).flatten.each do |file_id|
    name, visibility = build_files.fetch(file_id)
    if visibility_of.key?(name)
      errors << "JudoKit_iOS.xcodeproj lists #{name} more than once in the Headers build phase."
    end
    visibility_of[name] = visibility
  end

  (public_api | internal_api).sort.each do |name|
    should_be = public_api.include?(name) ? "Public" : "Project"
    actual = visibility_of[name]
    if actual.nil?
      errors << "JudoKit_iOS.xcodeproj: #{name} is not in the framework's Headers build phase. " \
        "Add it as #{should_be}."
    elsif actual != should_be
      errors << "JudoKit_iOS.xcodeproj: #{name} is #{actual}, should be #{should_be}."
    end
  end

  (visibility_of.keys.to_set - public_set - private_set).sort.each do |name|
    errors << "JudoKit_iOS.xcodeproj: #{name} is in the Headers build phase " \
      "but has no symlink in Source/include/ or Source/PrivateHeaders/."
  end
else
  errors << "Could not find the Headers build phase of the JudoKit_iOS framework target " \
    "in JudoKit_iOS.xcodeproj."
end

# 5. Public headers must not name types that only internal headers declare.
declared = lambda do |names|
  names.each_with_object(Set.new) do |name, types|
    path = path_of.call(name)
    next unless path.exist?

    text = strip_comments(path.read)
    DECLARATIONS.each { |pattern| types.merge(text.scan(pattern).flatten) }
  end
end

internal_only = declared.call(internal_api) - declared.call(public_api)
public_api.sort.each do |name|
  path = path_of.call(name)
  next unless path.exist?

  code = strip_comments(path.read).gsub(IMPORT, "") # importing is reported above
  (code.scan(/\b\w+\b/).to_set & internal_only).sort.each do |type_name|
    errors << "Public header #{name} names #{type_name}, which is declared only in an internal " \
      "header. Clients get a type they cannot use: make it public, or move the " \
      "member into an internal header."
  end
end

if errors.empty?
  puts "  #{public_links.length} public headers, #{private_links.length} internal headers: all consistent."
else
  errors.each { |message| puts "  - #{message}" }
  puts "#{errors.length} problem(s) found."
  log("ERROR", "Public headers do not agree with the umbrella header. See the problems listed above.")
  exit 1
end
