# frozen_string_literal: true

require "fileutils"
require "json"

module AiDev
  module ReactScaffold
    module_function

    def apply(root, name:, ts:, hook:, contract:, dry_run:)
      ext = ts ? "tsx" : "jsx"
      paths = ["src/components/#{name}.#{ext}"]
      paths << "src/hooks/#{hook}.#{ts ? 'ts' : 'js'}" if hook
      return paths if dry_run

      fields = contract_fields(root, contract)
      FileUtils.mkdir_p(root.join("src/components"))
      root.join(paths[0]).write(component(name, fields, ts))
      if hook
        FileUtils.mkdir_p(root.join("src/hooks"))
        root.join(paths[1]).write(hook_src(hook, fields, ts))
      end
      paths
    end

    def contract_fields(root, contract)
      return %w[id title] unless contract

      path = root.join(contract)
      data = path.file? ? JSON.parse(path.read) : {}
      Array(data.dig("json", "only") || data["attributes"]&.keys || %w[id title]).map(&:to_s)
    end

    def component(name, fields, ts)
      props = fields.reject { |f| f == "id" }
      if ts
        type = "type #{name}Props = {\n" + props.map { |f| "  #{f}: string\n" }.join + "}\n\n"
        "#{type}export function #{name}({ #{props.join(', ')} }: #{name}Props) {\n  return (\n    <div data-testid=\"#{name.downcase}\">\n      #{props.map { |f| "<span>{#{f}}</span>" }.join("\n      ")}\n    </div>\n  )\n}\n"
      else
        "export function #{name}({ #{props.join(', ')} }) {\n  return (\n    <div data-testid=\"#{name.downcase}\">\n      #{props.map { |f| "<span>{#{f}}</span>" }.join("\n      ")}\n    </div>\n  )\n}\n"
      end
    end

    def hook_src(hook, fields, ts)
      sample = fields.map { |f| "#{f}: #{f == 'id' ? '1' : "'#{f}'"}" }.join(", ")
      if ts
        "export type Item = {\n" + fields.map { |f| "  #{f}: #{f == 'id' ? 'number' : 'string'}\n" }.join + "}\n\nexport function #{hook}(): Item[] {\n  return [{ #{sample} }]\n}\n"
      else
        "export function #{hook}() {\n  return [{ #{sample} }]\n}\n"
      end
    end
  end
end
