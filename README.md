# Controllers

A module loader for Roblox Luau. It loads your ModuleScripts as controllers, lets them find each other by name or path, and calls a method on all of them at once. Lookups and calls do no searching at runtime, as all the work happens at load time.

## Usage

> [!NOTE]
> If two controllers have the same name, accessing them via a path is the right choice to avoid ambiguity. Methods that begin with `Call*` execute in sequential order and may stop if one of the methods causes an error, while `Spawn*` isolate them all within threads.
> The `Use` method keeps a reference at the top of the file until its loading is complete, it is not exactly the same as `GetController` because it solves the problem if two controllers need each other, it would be necessary to ensure that at least one of them was loaded in this scenario.

Main code:
```lua
  const Controllers  = require('path.to.controllers')
  Controllers.new(script:GetChildren())
  Controllers:CallMethod('Hello')
```

Inside a controller:
```lua
  const RegularInput = Controllers:GetController('Input')
  const CombatInput  = Controllers:GetController('Combat/Input')
  
  const Object  = {}

  Controllers.new(script:GetChildren())
  
  function Object:Hello(): ()
    print('Hello, World.')
  end

  return Object
```

### Aliases
Just like the inclusion of custom aliases in Roblox, the framework also offers the same support. Aliases provide a shorter alternative for reaching the same path.
```lua
Controllers.alias({
    Combat  = 'ReplicatedStorage/Game/Systems/Combat',
    Data    = 'ServerScriptService/Core/Data/Main',
})
Controllers.new(Modules)

const DataController  = Controllers:GetController('@Data')
const SwordController = Controllers:Use('@Combat/Sword')
```
