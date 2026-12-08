function v = getenv_def(name, def)
  v = getenv(name);
  if isempty(v), v = def; end
end
