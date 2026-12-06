--- @since 26.8.15
--- Greys the names of files git ignores, like neo-tree, in th.git.ignored. A fetcher lists what a
--- repo ignores, all of it at once, and the names are looked up as they are drawn: asking about each
--- folder's files as it is fetched greyed them a frame after the folder appeared.

-- the folder above a path, or nil at the top
local function up(path)
	return path:match("^(.+)/[^/]*$")
end

-- Whether path, or a folder it is in, is in the ignored list of the nearest repo above it.
local function ignored(repos, path)
	local root = up(path)
	while root and not repos[root] do
		root = up(root)
	end
	if not root then
		return false
	end
	local list, rel = repos[root], path:sub(#root + 2)
	while rel do
		if list[rel] then
			return true
		end
		rel = up(rel)
	end
	return false
end

local save = ya.sync(function(st, root, list)
	st.repos[root] = list
	ui.render()
end)

local function setup(st)
	st.repos = {}
	local style = Entity.style
	function Entity:style()
		local s = style(self)
		if self._file.is_hovered or not ignored(st.repos, tostring(self._file.url)) then
			return s
		end
		return s:patch(th.git and th.git.ignored or ui.Style():fg("darkgray"))
	end
end

local function repo(dir)
	repeat
		if fs.cha(dir:join(".git")) then
			return tostring(dir)
		end
		dir = dir.parent
	until not dir
end

local function fetch(_, job)
	local root = repo(job.files[1].url.base or job.files[1].url.parent)
	-- --directory names an ignored folder rather than everything in it
	local output = root
		and Command("git")
			:cwd(root)
			:arg({ "ls-files", "-z", "--others", "--ignored", "--exclude-standard", "--directory" })
			:stdout(Command.PIPED)
			:stderr(Command.NULL)
			:output()
	if output and output.status.success then
		local list = {}
		for p in output.stdout:gmatch("[^%z]+") do
			list[(p:gsub("/$", ""))] = true
		end
		save(root, list)
	end
	-- as git.yazi does: fetched again later, so a changed .gitignore shows
	return ya.co(function()
		for _, file in ipairs(job.files) do
			coroutine.yield(file, { retry = true })
		end
	end)
end

return { setup = setup, fetch = fetch }
