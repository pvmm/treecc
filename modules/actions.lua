local function find_rule(context, name)
  for _, child in ipairs(context.children) do
    if child.type == "function_call" and child.name == name then
      local rule_context = child.args[1]
      if not rule_context or rule_context.type ~= "context" then
        error(string.format("action rule `%s` requires a context", name))
      end
      return rule_context
    end
  end
  return nil
end

local function execute_rule(context, name, seen)
  if seen[name] then
    error(string.format("recursive action rule inclusion: %s", name))
  end
  local rule_context = find_rule(context, name)
  if not rule_context then
    error(string.format("unknown action rule `%s`", name))
  end
  seen[name] = true
  for _, command in ipairs(rule_context.children) do
    if command.type == "function_call" then
      if command.name == "include" then
        local included = command.args[1] and command.args[1].value
        if not included then
          error("include requires a rule name")
        end
        execute_rule(context, included, seen)
      else
        local ok = treecc.call_handler(command.name, command)
        if not ok then
          error(string.format("action command `%s` failed", command.name))
        end
      end
    end
  end
end

return {
  variable = function(command)
    local name = command.args[1]
    local value = command.args[2]
    if not name or name.type ~= "variable" or not name.value or
        not value or not value.value then
      error("variable requires a variable name and a value")
    end
    local variables = _G.treecc_variables or {}
    _G.treecc_variables = variables
    variables[name.value] = tostring(value.value)
    print(string.format("variable: %s = %s", name.value, tostring(value.value)))
  end,

  eol = function(command)
    local value = command.args[1] and command.args[1].value
    if value ~= "lf" and value ~= "crlf" and value ~= "native" then
      error("eol requires lf, crlf, or native")
    end
    _G.treecc_eol = value
    print(string.format("eol: %s", value))
  end,

  actions = function(command)
    local context = command.args[1]
    if not context or context.type ~= "context" then
      error("actions requires a context")
    end
    local rule = treecc.rule()
    if not rule or rule == "" then
      rule = "default"
    end
    print(string.format("actions: running rule %s", rule))
    execute_rule(context, rule, {})
  end,
}
