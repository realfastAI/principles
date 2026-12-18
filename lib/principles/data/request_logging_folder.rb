# typed: strict
# frozen_string_literal: true

require_relative "principles_directory"
require_relative "captured_requests"
require_relative "request_log_size_limit"
require_relative "settings_env_keys"
require "fileutils"
require "json"
require "tempfile"

module Principles
  # Every file and process this tool reads or writes. data/CLAUDE.md owns the boundary.
  module Data
    # The folder where the host writes each request it sends, with the files this tool writes beside them: the
    # .gitignore that has git ignore the folder, and the launch file that switches the capture. Each name is
    # relative to the folder.
    class RequestLoggingFolder
      NAME = "request-logging"
      FOLDER = "#{PrinciplesDirectory::FOLDER}/#{NAME}".freeze #: String
      IGNORE = ".gitignore"
      SETTINGS = "settings.json"
      # The sessions this project's session-start hook registered while request logging is on in the user's own
      # settings, one JSON object a line.
      REGISTRY = "sessions.jsonl"
      # How many bytes the logged requests here may take.
      SIZE_LIMIT = "size-cap.json"
      REQUESTS = "requests"
      # The host's one line per response it received, naming the request and response files and the session.
      INDEX = "#{REQUESTS}/#{CapturedRequests::INDEX}".freeze #: String

      #: (String) -> void
      def initialize(root)
        @root = root
        @directory = PrinciplesDirectory.new(root, NAME) #: PrinciplesDirectory
        freeze
      end

      # name as a path relative to the project.
      #: (String) -> String
      def relative(name) = "#{FOLDER}/#{name}"

      # name as an absolute path, as a launch file must name the folder the host writes to.
      #: (String) -> String
      def absolute(name) = File.join(@root, FOLDER, name)

      #: () -> bool
      def exist? = File.directory?(@directory.path)

      # Whether the folder holds a file by name.
      #: (String) -> bool
      def holds?(name) = File.file?(File.join(@directory.path, name))

      # Every file in the folder, as a name relative to it, sorted.
      #: () -> Array[String]
      def files
        base = @directory.path
        Dir.glob("**/*", File::FNM_DOTMATCH, base: base).select { |name| File.file?(File.join(base, name)) }.sort
      end

      # The host's requests/ folder here, with what it wrote there.
      #: () -> CapturedRequests
      def requests = CapturedRequests.new(File.join(@directory.path, REQUESTS), shown_as: relative(REQUESTS))

      # Every file the host wrote under requests/, but its index, sorted by name.
      #: () -> Array[CapturedRequests::CapturedFile]
      def captured_files = requests.captured_files

      # Each line of the host's index, leaving out a line that is not a JSON object naming a session and its files.
      #: () -> Array[CapturedRequests::IndexLine]
      def index_lines = requests.index_lines

      # Writes name, creating the folder readable only by its owner, since what it holds is a whole session's context.
      #: (String, String) -> void
      def write(name, text)
        target = File.join(@directory.path, name)
        FileUtils.mkdir_p(File.dirname(target), mode: 0o700)
        Tempfile.create(["request-logging", ".tmp"], File.dirname(target)) do |temporary|
          temporary.write(text)
          temporary.flush
          File.rename(temporary.path, target)
        end
      end

      # Each line of the registry, as written; none while it is absent.
      #: () -> Array[String]
      def registry_lines
        path = File.join(@directory.path, REGISTRY)
        File.file?(path) ? File.readlines(path, chomp: true) : []
      end

      # Each session the registry names, in the order it was registered, leaving out a line that names none.
      #: () -> Array[String]
      def registered_session_ids = RegistryLines.new(registry_lines).session_ids

      # Adds line to the end of the registry, so two sessions starting at once each keep theirs.
      #: (String) -> void
      def append_to_registry(line)
        File.open(File.join(@directory.path, REGISTRY), "a", 0o600) { it.write("#{line}\n") }
      end

      # The names of the env entries the launch file sets, as SettingsEnvKeys reads them: none while it is absent, and
      # nil when it cannot be read.
      #: () -> Array[String]?
      def launch_env_keys
        path = File.join(@directory.path, SETTINGS)
        File.file?(path) ? SettingsEnvKeys.of(File.read(path)) : []
      rescue SystemCallError
        nil
      end

      # Writes the launch file, its fields as JSON.
      #: (Hash[String, untyped]) -> void
      def write_settings(fields) = write(SETTINGS, self.class.settings_text(fields))

      # The launch file's text for fields.
      #: (Hash[String, untyped]) -> String
      def self.settings_text(fields) = "#{JSON.pretty_generate(fields)}\n"

      # Whether the file name holds exactly text; never one absent or unreadable.
      #: (String, String) -> bool
      def holds_text?(name, text)
        path = File.join(@directory.path, name)
        File.file?(path) && File.read(path) == text
      rescue SystemCallError
        false
      end

      # How many bytes the logged requests here may take, as its file says; a link or a folder there is unreadable.
      #: () -> RequestLogSizeLimit
      def size_limit
        path = File.join(@directory.path, SIZE_LIMIT)
        File.lstat(path).file? ? RequestLogSizeLimit.in(File.read(path)) : RequestLogSizeLimit::UNREADABLE
      rescue Errno::ENOENT
        RequestLogSizeLimit::NONE
      rescue SystemCallError
        RequestLogSizeLimit::UNREADABLE
      end

      #: (Integer) -> void
      def write_size_limit(bytes) = write(SIZE_LIMIT, RequestLogSizeLimit.text(bytes))

      #: (String) -> void
      def remove(name) = File.delete(File.join(@directory.path, name))

      # Removes one file the host wrote directly under requests/, refusing any other name.
      #: (String) -> void
      def remove_request(name) = requests.remove_request(name)

      # The requests the host captured here, scanned by jq and rg.
      #: () -> LoggedRequestScan
      def scan = requests.scan

      # Removes the folder when nothing is left in it.
      #: () -> void
      def remove_if_empty
        Dir.rmdir(@directory.path) if exist? && Dir.empty?(@directory.path)
      end
    end

    # The registry's lines read as the sessions they name, shared by the folder and its stand-in.
    class RegistryLines
      #: (Array[String]) -> void
      def initialize(lines)
        @lines = lines
        freeze
      end

      #: () -> Array[String]
      def session_ids
        @lines.filter_map do |line|
          fields = JSON.parse(line)
          fields["session_id"] if fields.is_a?(Hash) && fields["session_id"].is_a?(String)
        rescue JSON::ParserError
          nil
        end
      end
    end
  end
end
