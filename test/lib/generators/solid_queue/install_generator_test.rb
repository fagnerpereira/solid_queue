# frozen_string_literal: true

require "test_helper"
require "generators/solid_queue/install/install_generator"

class SolidQueue::InstallGeneratorTest < Rails::Generators::TestCase
  tests SolidQueue::InstallGenerator
  destination File.expand_path("../../../../tmp", __dir__)
  setup :prepare_destination

  setup do
    dummy_app_fixture = File.expand_path("../../../fixtures/generators/dummy_app", __dir__)
    FileUtils.cp_r(Dir.glob("#{dummy_app_fixture}/*"), destination_root)
  end

  test "generator creates files with default production environment" do
    run_generator

    assert_file "#{destination_root}/config/queue.yml", expected_queue_config
    assert_file "#{destination_root}/config/recurring.yml", expected_recurring_config
    assert_file "#{destination_root}/db/queue_schema.rb"
    assert_file "#{destination_root}/bin/jobs", expected_bin_jobs

    # Check bin/jobs is executable
    bin_jobs_path = File.join(destination_root, "bin/jobs")
    assert File.executable?(bin_jobs_path), "bin/jobs should be executable"

    # Verify production environment is configured
    assert_file "#{destination_root}/config/environments/production.rb", /config\.active_job\.queue_adapter = :solid_queue\n/
    assert_file "#{destination_root}/config/environments/production.rb", /config\.solid_queue\.connects_to = \{ database: \{ writing: :queue \} \}\n/

    # Verify other environments are not modified
    assert_file "#{destination_root}/config/environments/development.rb", /# config\.active_job\.queue_adapter = :async/
    assert_file "#{destination_root}/config/environments/test.rb" do |content|
      assert_no_match(/config\.solid_queue\.connects_to/, content)
    end
  end

  test "generator with short environment flag for development" do
    run_generator(["-e", "development"])

    assert_file "#{destination_root}/config/queue.yml"
    assert_file "#{destination_root}/config/recurring.yml"
    assert_file "#{destination_root}/db/queue_schema.rb"
    assert_file "#{destination_root}/bin/jobs"

    # Verify development environment is configured
    assert_file "#{destination_root}/config/environments/development.rb", /config\.active_job\.queue_adapter = :solid_queue\n/
    assert_file "#{destination_root}/config/environments/development.rb", /config\.solid_queue\.connects_to = \{ database: \{ writing: :queue \} \}\n/

    # Verify production is not modified
    assert_file "#{destination_root}/config/environments/production.rb", /# config\.active_job\.queue_adapter = :async/
    assert_file "#{destination_root}/config/environments/production.rb" do |content|
      assert_no_match(/config\.solid_queue\.connects_to/, content)
    end
  end

  test "generator with long environment flag for development" do
    run_generator(["--environment=development"])

    assert_file "#{destination_root}/config/queue.yml"
    assert_file "#{destination_root}/config/recurring.yml"
    assert_file "#{destination_root}/db/queue_schema.rb"
    assert_file "#{destination_root}/bin/jobs"

    # Verify development environment is configured
    assert_file "#{destination_root}/config/environments/development.rb", /config\.active_job\.queue_adapter = :solid_queue\n/
    assert_file "#{destination_root}/config/environments/development.rb", /config\.solid_queue\.connects_to = \{ database: \{ writing: :queue \} \}\n/

    # Verify production is not modified
    assert_file "#{destination_root}/config/environments/production.rb", /# config\.active_job\.queue_adapter = :async/
    assert_file "#{destination_root}/config/environments/production.rb" do |content|
      assert_no_match(/config\.solid_queue\.connects_to/, content)
    end
  end

  test "generator with short environment flag for test" do
    run_generator(["-e", "test"])

    assert_file "#{destination_root}/config/queue.yml"
    assert_file "#{destination_root}/config/recurring.yml"
    assert_file "#{destination_root}/db/queue_schema.rb"
    assert_file "#{destination_root}/bin/jobs"

    # Verify test environment is configured
    assert_file "#{destination_root}/config/environments/test.rb", /config\.active_job\.queue_adapter = :solid_queue\n/
    assert_file "#{destination_root}/config/environments/test.rb", /config\.solid_queue\.connects_to = \{ database: \{ writing: :queue \} \}\n/

    # Verify production is not modified
    assert_file "#{destination_root}/config/environments/production.rb", /# config\.active_job\.queue_adapter = :async/
    assert_file "#{destination_root}/config/environments/production.rb" do |content|
      assert_no_match(/config\.solid_queue\.connects_to/, content)
    end
  end

  test "generator with long environment flag for test" do
    run_generator(["--environment=test"])

    assert_file "#{destination_root}/config/queue.yml"
    assert_file "#{destination_root}/config/recurring.yml"
    assert_file "#{destination_root}/db/queue_schema.rb"
    assert_file "#{destination_root}/bin/jobs"

    # Verify test environment is configured
    assert_file "#{destination_root}/config/environments/test.rb", /config\.active_job\.queue_adapter = :solid_queue\n/
    assert_file "#{destination_root}/config/environments/test.rb", /config\.solid_queue\.connects_to = \{ database: \{ writing: :queue \} \}\n/

    # Verify production is not modified
    assert_file "#{destination_root}/config/environments/production.rb", /# config\.active_job\.queue_adapter = :async/
    assert_file "#{destination_root}/config/environments/production.rb" do |content|
      assert_no_match(/config\.solid_queue\.connects_to/, content)
    end
  end

  test "generator with custom staging environment" do
    run_generator(["-e", "staging"])

    assert_file "#{destination_root}/config/queue.yml"
    assert_file "#{destination_root}/config/recurring.yml"
    assert_file "#{destination_root}/db/queue_schema.rb"
    assert_file "#{destination_root}/bin/jobs"

    # Verify staging environment is configured
    assert_file "#{destination_root}/config/environments/staging.rb", /config\.active_job\.queue_adapter = :solid_queue\n/
    assert_file "#{destination_root}/config/environments/staging.rb", /config\.solid_queue\.connects_to = \{ database: \{ writing: :queue \} \}\n/

    # Verify production is not modified
    assert_file "#{destination_root}/config/environments/production.rb", /# config\.active_job\.queue_adapter = :async/
    assert_file "#{destination_root}/config/environments/production.rb" do |content|
      assert_no_match(/config\.solid_queue\.connects_to/, content)
    end
  end

  private

  def expected_queue_config
    <<~YAML
      default: &default
        dispatchers:
          - polling_interval: 1
            batch_size: 500
        workers:
          - queues: "*"
            threads: 3
            processes: <%= ENV.fetch("JOB_CONCURRENCY", 1) %>
            polling_interval: 0.1

      development:
        <<: *default

      test:
        <<: *default

      production:
        <<: *default
    YAML
  end

  def expected_recurring_config
    <<~YAML
      # examples:
      #   periodic_cleanup:
      #     class: CleanSoftDeletedRecordsJob
      #     queue: background
      #     args: [ 1000, { batch_size: 500 } ]
      #     schedule: every hour
      #   periodic_cleanup_with_command:
      #     command: "SoftDeletedRecord.due.delete_all"
      #     priority: 2
      #     schedule: at 5am every day

      production:
        clear_solid_queue_finished_jobs:
          command: "SolidQueue::Job.clear_finished_in_batches(sleep_between_batches: 0.3)"
          schedule: every hour at minute 12
    YAML
  end

  def expected_bin_jobs
    <<~RUBY
      #!/usr/bin/env ruby

      require_relative "../config/environment"
      require "solid_queue/cli"

      SolidQueue::Cli.start(ARGV)
    RUBY
  end
end
