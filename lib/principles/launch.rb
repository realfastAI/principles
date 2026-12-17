# typed: strict
# frozen_string_literal: true

require "tmpdir"
require_relative "version"
require_relative "data/running_version"
require_relative "data/principles_on_path"
require_relative "data/tools_on_path"
require_relative "data/process_ancestry"
require_relative "controllers/command"
require_relative "controllers/running_tool"

module Principles
  # This process as its entry point launched it: the executable that entry point names itself by, the Gemfile bundler
  # runs it under, the file it was launched as, PATH, the host PRINCIPLES_HOST names, the folder it started in and its
  # temporary folder, read here so that no layer reads them. It gives every controller the same RunningTool.
  class Launch
    # This process as exe/principles launched it, under bundle exec or not: a BUNDLE_GEMFILE left set with no
    # bundler loaded is not a run under bundler. Only the entry point asks, so a run in process keeps its own.
    #: () -> Launch
    def self.of_this_process = new(bundle_gemfile: (ENV.fetch("BUNDLE_GEMFILE", nil) if defined?(::Bundler)))

    # bundle_gemfile is the Gemfile bundler runs this process under, or nil when it runs without bundler.
    #: (?String, ?bundle_gemfile: String?) -> void
    def initialize(executable = Controllers::Command::INVOCATION, bundle_gemfile: nil)
      @executable = executable
      @bundle_gemfile = bundle_gemfile
      freeze
    end

    # This run of the tool: the executable it was invoked as, its version, and what PATH and its folder say of it,
    # each read only when a command needs it.
    #: () -> Controllers::RunningTool
    def running_tool
      Controllers::RunningTool::UnderHost.new(
        ENV.fetch("PRINCIPLES_HOST", nil),
        executable: @executable, version: -> { running_version }, on_path: path_says,
        started: Controllers::RunningTool::Started.new(
          cwd: started_in, temp_directory: Dir.tmpdir,
          host_ancestry: -> { Data::ProcessAncestry.new(Process.pid).command_lines },
          copy_folder: File.realpath(File.expand_path("../..", __dir__))
        ),
        bundle_gemfile: @bundle_gemfile
      )
    end

    private

    # What PATH says of this run, each fact read only when a command asks for it.
    #: () -> Controllers::RunningTool::OnPath
    def path_says
      Controllers::RunningTool::OnPath.new(other: ->(asking) { on_path.other(asking) },
                                           launched: -> { on_path.own_first? },
                                           tool: ->(tool) { Data::ToolsOnPath.new(path).include?(tool) })
    end

    # The folder this run was started in, by its real path, as a project's root is given, or nil when it is gone.
    #: () -> String?
    def started_in
      File.realpath(Dir.pwd)
    rescue SystemCallError
      nil
    end

    # The principles on PATH, against this run's own file: the plugin's bin or a RubyGems binstub when either
    # launched it, else this tool's executable.
    #: () -> Data::PrinciplesOnPath
    def on_path = Data::PrinciplesOnPath.new(path, own: File.expand_path($PROGRAM_NAME))

    #: () -> String
    def path = ENV.fetch("PATH", "")

    # The version of this tool that is running, as a build stamped it or a checkout's commit gives it.
    #: () -> String
    def running_version = Data::RunningVersion.new(release: RELEASE, built: BUILT_VERSION).to_s
  end
end
