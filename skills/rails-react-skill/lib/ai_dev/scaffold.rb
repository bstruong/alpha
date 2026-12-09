# frozen_string_literal: true

require "fileutils"
require "json"

module AiDev
  module Scaffold
    module_function

    def apply(root, name:, fields:, actions:, json:)
      u = name.split("/").last.gsub(/([a-z])([A-Z])/, '\\1_\\2').downcase
      cls = u.split("_").map(&:capitalize).join
      table = "#{u}s"
      cols = fields.map { |f| f.split(":", 2) }.map { |n, t| [n, t || "string"] }
      paths = []
      paths << write_model(root, u, cls)
      paths << write_migration(root, u, table, cols)
      paths << write_controller(root, u, cls, table, cols, actions, json)
      paths << patch_routes(root, table, actions)
      paths << write_contract(root, u, table, cols, actions) if json
      paths << write_integration_test(root, u, cls, table) if json
      paths
    end

    def write_model(root, u, cls)
      path = root.join("app/models/#{u}.rb")
      FileUtils.mkdir_p(path.dirname)
      path.write("# frozen_string_literal: true\n\nclass #{cls} < ApplicationRecord\nend\n") unless path.file?
      path.relative_path_from(root).to_s
    end

    def write_migration(root, u, table, cols)
      ts = Time.now.utc.strftime("%Y%m%d%H%M%S")
      rel = "db/migrate/#{ts}_create_#{table}.rb"
      path = root.join(rel)
      FileUtils.mkdir_p(path.dirname)
      lines = cols.map { |n, t| "      t.#{t} :#{n}" }.join("\n")
      path.write("class Create#{table.split('_').map(&:capitalize).join} < ActiveRecord::Migration[8.0]\n  def change\n    create_table :#{table} do |t|\n#{lines}\n      t.timestamps\n    end\n  end\nend\n")
      rel
    end

    def write_controller(root, u, cls, table, cols, actions, json)
      path = root.join("app/controllers/#{table}_controller.rb")
      FileUtils.mkdir_p(path.dirname)
      permit = cols.map { |n, _| ":#{n}" }.join(", ")
      only = (["id"] + cols.map(&:first)).map { |n| "\"#{n}\"" }.join(", ")
      body = actions.split(",").map(&:strip).filter_map do |a|
        case a
        when "index"
          json ? "  def index\n    render json: #{cls}.order(:id).as_json(only: [#{only}])\n  end" : "  def index\n    @#{table} = #{cls}.order(:id)\n  end"
        when "create"
          if json
            "  def create\n    rec = #{cls}.new(params.require(:#{u}).permit(#{permit}))\n    if rec.save\n      render json: rec.as_json(only: [#{only}]), status: :created\n    else\n      render json: { errors: rec.errors }, status: :unprocessable_entity\n    end\n  end"
          else
            "  def create\n    @#{u} = #{cls}.new(params.require(:#{u}).permit(#{permit}))\n    if @#{u}.save\n      redirect_to #{table}_path\n    else\n      render :index, status: :unprocessable_entity\n    end\n  end"
          end
        when "show"
          json ? "  def show\n    render json: #{cls}.find(params[:id]).as_json(only: [#{only}])\n  end" : "  def show\n    @#{u} = #{cls}.find(params[:id])\n  end"
        when "update"
          "  def update\n    rec = #{cls}.find(params[:id])\n    if rec.update(params.require(:#{u}).permit(#{permit}))\n      render json: rec.as_json(only: [#{only}])\n    else\n      render json: { errors: rec.errors }, status: :unprocessable_entity\n    end\n  end"
        when "destroy"
          "  def destroy\n    #{cls}.find(params[:id]).destroy!\n    head :no_content\n  end"
        end
      end.join("\n\n")
      path.write("# frozen_string_literal: true\n\nclass #{cls}sController < ApplicationController\n#{body}\nend\n")
      path.relative_path_from(root).to_s
    end

    def patch_routes(root, table, actions)
      path = root.join("config/routes.rb")
      raise Errno::ENOENT, path.to_s unless path.file?

      only = actions.split(",").map { |a| ":#{a.strip}" }.join(", ")
      line = "  resources :#{table}, only: [ #{only} ]"
      text = path.read
      unless text.include?("resources :#{table}")
        text = text.sub(/Rails\.application\.routes\.draw do\n/, "Rails.application.routes.draw do\n#{line}\n")
        path.write(text)
      end
      "config/routes.rb"
    end

    def write_contract(root, u, table, cols, actions)
      path = root.join("contracts/#{u}.json")
      FileUtils.mkdir_p(path.dirname)
      attrs = cols.to_h { |n, t| [n, t] }.merge("id" => "integer")
      path.write(JSON.pretty_generate(name: u, resource: table, actions: actions.split(",").map(&:strip), attributes: attrs, json: { only: ["id"] + cols.map(&:first) }))
      path.relative_path_from(root).to_s
    end

    def write_integration_test(root, u, cls, table)
      path = root.join("test/integration/#{table}_test.rb")
      FileUtils.mkdir_p(path.dirname)
      unless path.file?
        path.write("# frozen_string_literal: true\n\nrequire \"test_helper\"\n\nclass #{cls}sTest < ActionDispatch::IntegrationTest\n  test \"index hits #{cls}\" do\n    get #{table}_url\n    assert_response :success\n    assert_kind_of #{cls}, #{cls}.new\n  end\nend\n")
      end
      path.relative_path_from(root).to_s
    end
  end
end
