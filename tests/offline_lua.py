"""Load the verified build runtime for isolated Lua fixtures."""
from pathlib import Path
import ctypes as c
import hashlib


def run(lua, mkdir=None):
    dll = Path('PalDuoLua53.dll').resolve()
    digest = hashlib.sha256(dll.read_bytes()).hexdigest().upper()
    assert digest in Path('compile.cs').read_text('utf-8-sig')
    runtime = c.CDLL(str(dll))
    runtime.luaL_newstate.restype = c.c_void_p
    runtime.lua_tolstring.restype = c.c_char_p
    state = c.c_void_p(runtime.luaL_newstate())
    if not state:
        raise MemoryError('Lua state allocation failed')
    try:
        runtime.luaL_openlibs(state)
        if mkdir:
            callback = c.CFUNCTYPE(c.c_int, c.c_void_p)(mkdir)
            runtime.lua_pushcclosure(state, callback, 0)
            runtime.lua_setglobal(state, b'mockMkdir')
        if (runtime.luaL_loadstring(state, lua.encode()) or
                runtime.lua_pcallk(state, 0, 1, 0, 0, None)):
            raise RuntimeError(runtime.lua_tolstring(state, -1, None).decode())
        return runtime.lua_tolstring(state, -1, None).decode()
    finally:
        runtime.lua_close(state)
