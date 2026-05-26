-- SintrixLua.lua v0.5.9 (decoded from CE custom Base85 encoding, inlined)
do
  -- Sintrix Lua Scripts v0.5.9
  -- Collection of Lua scripts for ease of use. Not all scripts are made by us.
  -- Credits added to functions that aren't ours :)
  -- Extra Thanks to Leunsel for helping me get this to work

  function help()
    print("=============== TABLE FUNCTIONS ===============")
    print("-- startTable(process, title, footer)")
    print("       Attaches CE to process, sets window title and footer text\n")
    print("-- setAddressListPicture(picture, opacity, addressListFontColour)")
    print("       Sets Background picture for addresslist box\n")
    print("-- addCompactMenu()")
    print("       Adds compact mode option to menu\n")
    print("-- cycleFullCompact(sender, force)")
    print("       Cycles Compact Mode view\n")
    print("-- checkUpdate(categorySlug)")
    print("       checks for latest table version\n")
    print("-- resetClick()")
    print("       deactivates script box after 60 ms so that the script doesnt stay activated after clicking it\n")
    print("=============== DATA FUNCTIONS ===============")
    print("-- deleteStructures()")
    print("       Deletes all Existing Structures\n")
    print("-- readByType(address, offset, datatype)")
    print("       One function to read bytes, smallintegers, integers, floats, qwords, strings, pointers and doubles so it can be dynamically used in functions\n")
    print("-- writeByType(address, offset, datatype, newvalue)")
    print("       One function to write bytes, smallintegers, integers, floats, qwords, strings, pointers and doubles so it can be dynamically used in functions\n")
    print("-- panraven()")
    print("       Adds 14 byte jumps to AA (Credits to panraven)\n")
    print("-- generateCustomPointerChainScript()")
    print("       Generates a Lua script to pull the pointer for the currently selected memory record\n")
    print("=============== MONO FUNCTIONS ===============")
    print("-- ensureMono()")
    print("      Makes sure MonoDataCollector is active\n")
    print("-- mono_invoker(domain, classname, funcname, address, args)")
    print("      Simplified mono invoke function, invoke a function by giving a domain, classname, function name, address/instance, and args object\n")
    print("-- mono_invokeAll(domain, classname, funcname, args)")
    print("      Does a mono_invoke for all instances of class\n")
    print("-- mono_getInstancesWithValue(domain, classname, offset, datatype, targetamount, newvalue)")
    print("      Goes through all suggested instances and finds the ones with a particular value then returns them as an array\n")
    print("-- mono_printInstances(domain, classname)")
    print("      Finds all instances by domain and classname and prints them in log\n")
    print("-- mono_printInstancesWithValue(domain, classname, offset, datatype, targetamount)")
    print("      Goes through all suggested instances and finds the ones with a particular value then prints the instance address\n")
    print("-- mono_writeToAllInstances(domain, classname, offset, datatype, newvalue)")
    print("      Goes through all suggested instances and writes set value at offset to given value\n")
    print("-- mono_reWriteToAllInstances(domain, classname, offset, datatype, targetamount, newvalue)")
    print("      Goes through all suggested instances and finds the ones with a particular value then rewrites that value\n")
    print("-- mono_copyValueToAllInstances(domain, classname, targetInstance, offset, datatype)")
    print("      Takes the value at the given instance and offset and copies it over to all instances of given name\n")
    print("-- mono_name_getStaticFieldValue(domain, classname, staticfield, method)")
    print("      Tries to get the static field value of a mono class by name method is 0 or 1\n")
    print("-- mono_offsetChangeComparer(domain, classname, offset, datatype, value)")
    print("      Finds All Instances With given value at offset, then after change finds all again and scans for changes\n")
  end

  function ensureMono()
    if not monopipe then
      if LaunchMonoDataCollector() == 0 then
        ShowMessage('Failed To Launch Mono Data Collector')
      end
    end
  end

  function deleteStructures() -- Credits To GreenHouse
    MainForm.HelpContext = 0
    if getStructureCount() ~= 0 then
      for i = getStructureCount() - 1, 0, -1 do
        getStructure(i).removeFromGlobalStructureList()
      end
    end
    singleStruct = nil
  end

  function resetClick(memrec)
    synchronize(function()
      local Timer = createTimer(nil)
      Timer.Interval = 60
      Timer.OnTimer = function(t)
        memrec.Active = false
        t.destroy()
      end
      Timer.Enabled = true
    end)
  end

  function checkUpdate(categorySlug)
    local TRAINER_VERSION = MainForm.Caption:match("v(%d+%.%d+%.%d+%.%d+)")
    local url = "https://sintrix.net/api/admin/latest-version/" .. categorySlug
    local downloadUrl = "https://sintrix.net/game/" .. categorySlug

    local function compareVersions(version1, version2)
      local v1 = {}
      local v2 = {}
      for num in version1:gmatch("%d+") do
        table.insert(v1, tonumber(num))
      end
      for num in version2:gmatch("%d+") do
        table.insert(v2, tonumber(num))
      end
      for i = 1, math.max(#v1, #v2) do
        local num1 = v1[i] or 0
        local num2 = v2[i] or 0
        if num1 > num2 then return 1 end
        if num1 < num2 then return -1 end
      end
      return 0
    end

    local http = getInternet()
    local response = http.getURL(url)
    if response then
      local latestVersion = response:match('"version":"(%d+%.%d+%.%d+%.%d+)"')
      if latestVersion and compareVersions(latestVersion, TRAINER_VERSION) > 0 then
        local result = messageDialog(
          "Update Available!\n\nA new version of the table is available.\n\n" ..
          "Current Version: " .. TRAINER_VERSION .. "\n" ..
          "Latest Version: " .. latestVersion .. "\n\n" ..
          "It's recommended to update to avoid potential compatibility issues.\nWould you like to download the latest version now?",
          mtWarning,
          mbYes,
          mbNo
        )
        if result == mrYes then
          shellExecute(downloadUrl)
        end
        return
      end
    end
  end

  function startTable(process, title, footer)
    -- Credits to Dr. NHA, cfemen and Akira
    OpenProcess(process)
    if getOpenedProcessID() == 0 then
      ShowMessage("Failed To Attach To Process")
      error("Failed To Attach To Process")
    end
    if not (MainForm.Caption):match(title) then
      MainForm.Caption = title .. ' ~ ' .. MainForm.Caption
    end
    AddressList.List.Font.Style = '[fsBold]'

    -- Credits to Dr NHA, cfemen and akira
    if MainForm.lblSigned.Caption:match(footer) == nil then
      local Main = MainForm.lblSigned
      local MadeBy = createPanel(Main.Parent)
      MadeBy.AutoSize = true
      MadeBy.Anchors = '[akTop,akRight,akLeft]'
      MadeBy.AnchorSideTop.Control = MadeBy.Parent
      MadeBy.AnchorSideTop.Side = asrCenter
      MadeBy.AnchorSideRight.Control = MainForm.CommentButton
      MadeBy.AnchorSideRight.Side = asrLeft
      MadeBy.AnchorSideLeft.Control = MainForm.advancedbutton
      MadeBy.AnchorSideLeft.Side = asrRight
      Main.Parent = MadeBy
      Main.Visible = true
      Main.Caption = footer
      Main.Font.Size = 12
      Main.Font.Style = '[fsBold]'
      Main.Font.Quality = 'fqCleartypeNatural'
      Main.AnchorSideTop.Control = MadeBy
      Main.AnchorSideTop.Side = asrCenter
      Main.AnchorSideLeft.Control = MadeBy
      Main.AnchorSideLeft.Side = asrCenter
    end

    addCompactMenu()
    cycleFullCompact(nil, true)
  end

  function setAddressListPicture(picture, opacity, addressListFontColour)
    if picture == nil then error('Invalid picture to assign to the address list.') end
    if opacity == nil or opacity < 0 or opacity > 255 then opacity = 255 end
    local image = image or createImage(MainForm.Panel1)
    image.Left = 0
    image.Top = 0
    image.Align = 'alClient'
    image.AutoSize = true
    image.Stretch = true
    image.Picture.loadFromStream(findTableFile(picture).Stream)
    image.sendToBack()
    AddressList.setLayeredAttributes(0xFFFFFF, opacity, 0x2)
    MainForm.Panel1.setLayeredAttributes(0xFFFFFF, 255, 0x2)
    AddressList.List.Font.Color = addressListFontColour or 0xFFFFFF
  end

  function cycleFullCompact(sender, force)
    local state = not (compactmenuitem.Caption == 'Compact View Mode')
    if force ~= nil then
      state = not force
    end
    compactmenuitem.Caption = state and 'Compact View Mode' or 'Full View Mode'
    getMainForm().Splitter1.Visible = state
    getMainForm().Panel5.Visible = state
  end

  function addCompactMenu()
    if compactmenualreadyexists then return end
    local parent = getMainForm().Menu.Items
    compactmenuitem = createMenuItem(parent)
    parent.add(compactmenuitem)
    compactmenuitem.Caption = 'Compact View Mode'
    compactmenuitem.OnClick = cycleFullCompact
    compactmenualreadyexists = 'yes'
  end

  function split(inputstr, sep)
    if sep == nil then sep = "%s" end
    local t = {}
    for str in string.gmatch(inputstr, "([^" .. sep .. "]+)") do
      table.insert(t, str)
    end
    return t
  end

  function generateCustomPointerChainScript()
    local name = inputQuery("Pointer Name", "Enter a name for the pointer:", "")
    if name == nil or name == "" then
      print("No name provided, aborting.")
      return
    end

    local addressList = getAddressList()
    local memRecord = addressList.SelectedRecord
    if not memRecord then
      print("No memory record selected!")
      return
    end

    local addressStr = memRecord.Address
    local parts = split(addressStr, "+")
    local moduleName = parts[1] or "??"
    local baseOffset = parts[2] or "0"

    local scriptLines = {}
    table.insert(scriptLines, string.format("local Base = getAddress(\"%s\");", moduleName))
    table.insert(scriptLines, string.format("local mBase = Base + %s;", baseOffset))

    local pointerChain = "mBase"
    local offsetTable = {}

    if memRecord.Offset and memRecord.OffsetCount and memRecord.OffsetCount > 0 then
      for i = 0, memRecord.OffsetCount - 1 do
        local off = memRecord.Offset[i]
        if off == nil then
          off = memRecord.Offset[i + 1]
        end
        if off then
          table.insert(offsetTable, off)
          print("Found Offset[" .. i .. "] = 0x" .. string.format("%X", off))
        else
          print("Offset[" .. i .. "] not found")
        end
      end
    else
      if memRecord.OffsetString and memRecord.OffsetString ~= "" then
        local offsetParts = split(memRecord.OffsetString, ";")
        for i, v in ipairs(offsetParts) do
          local offset = tonumber(v)
          if offset then
            table.insert(offsetTable, offset)
          end
        end
      else
        print("No offsets found in the memory record!")
      end
    end

    for i, offset in ipairs(offsetTable) do
      pointerChain = string.format("readPointer(%s + 0x%X)", pointerChain, offset)
    end

    local pointerVar = name .. "Pointer"
    local symbolName = name .. "ptr"
    local pointerStringVar = name .. "ptrstring"

    table.insert(scriptLines, string.format("local %s = %s;", pointerVar, pointerChain))
    table.insert(scriptLines, string.format('registerSymbol("%s", %s );', symbolName, pointerVar))
    table.insert(scriptLines, string.format('%s = string.format("0x%%X", %s )', pointerStringVar, pointerVar))

    local generatedScript = table.concat(scriptLines, "\n")
    print("Generated script:")
    print("--------------------------------------------------")
    print(generatedScript)
    print("--------------------------------------------------")
  end

  function mono_name_getStaticFieldValue(domain, classname, staticfield, method)
    local cid = mono_findClass(domain, classname)
    if not cid then
      print("Class not found:", classname)
      return nil
    end

    if method == 0 then
      local fields = mono_class_enumFields(cid, true)
      if not fields then
        print("No fields found in class:", classname)
        return nil
      end
      for i in pairs(fields) do
        if fields[i].isStatic and fields[i].name == staticfield then
          return mono_class_getStaticFieldValue(cid, fields[i].field)
        end
      end
      print("Static field not found:", staticfield)
      return nil
    elseif method == 1 then
      local address = mono_class_getStaticFieldAddress('', cid)
      if not address then
        print("Failed to get static field address")
        return nil
      end
      local fields = mono_class_enumFields(cid, true)
      if not fields then
        print("No fields found in class:", classname)
        return nil
      end
      for i in pairs(fields) do
        if fields[i].isStatic and fields[i].name == staticfield then
          return address + fields[i].offset
        end
      end
      print("Static field not found:", staticfield)
      return nil
    else
      print("Invalid method provided:", method)
      return nil
    end
  end

  function readByType(address, offset, datatype)
    local dtype = string.lower(datatype)
    if dtype == 'double' then
      return readDouble(address + offset)
    elseif dtype == 'float' then
      return readFloat(address + offset)
    elseif dtype == 'integer' then
      return readInteger(address + offset)
    elseif dtype == 'byte' then
      return readByte(address + offset)
    elseif dtype == 'qword' then
      return readQword(address + offset)
    elseif dtype == 'string' then
      return readString(address + offset)
    elseif dtype == 'pointer' then
      return readPointer(address + offset)
    elseif dtype == 'smallinteger' then
      return readSmallInteger(address + offset)
    else
      error("Unsupported data type: " .. datatype)
    end
  end

  function writeByType(address, offset, datatype, newvalue)
    local dtype = string.lower(datatype)
    if dtype == 'double' then
      writeDouble(address + offset, newvalue)
    elseif dtype == 'float' then
      writeFloat(address + offset, newvalue)
    elseif dtype == 'integer' then
      writeInteger(address + offset, newvalue)
    elseif dtype == 'byte' then
      writeByte(address + offset, newvalue)
    elseif dtype == 'qword' then
      writeQword(address + offset, newvalue)
    elseif dtype == 'string' then
      writeString(address + offset, newvalue)
    elseif dtype == 'pointer' then
      writePointer(address + offset, newvalue)
    elseif dtype == 'smallinteger' then
      writeSmallInteger(address + offset, newvalue)
    else
      error("Unsupported data type: " .. datatype)
    end
  end

  function mono_invoker(domain, classname, funcname, address, args)
    address = address or 0x0
    args = args or {}
    local method = mono_findMethod(domain, classname, funcname)
    if method == nil then
      print("Unable to find method")
      return
    end
    local success, result = pcall(mono_invoke_method, domain, method, address, args)
    if not success then
      print("Error invoking method: " .. tostring(result))
      return nil
    end
    return result
  end

  function mono_invokeAll(domain, classname, funcname, args)
    local cid = mono_findClass(domain, classname)
    if cid == nil then
      print("Class '" .. classname .. "' not found in domain '" .. domain .. "'.")
      return
    end
    local instances = mono_class_findInstancesOfClassListOnly(cid)
    if instances == nil or #instances == 0 then
      print("No instances of class '" .. classname .. "' found.")
      return
    end
    local results = {}
    for _, instance in ipairs(instances) do
      local instanceStr = string.format("0x%x", instance)
      local success, result = pcall(function()
        return mono_invoker(domain, classname, funcname, instance, args)
      end)
      if success then
        print("Instance: " .. instanceStr .. " -> Result: " .. tostring(result))
        table.insert(results, { instance = instanceStr, result = result })
      else
        print("Error invoking function on instance: " .. instanceStr .. ". Error: " .. tostring(result))
        table.insert(results, { instance = instanceStr, result = nil, error = result })
      end
    end
    return results
  end

  function mono_printInstances(domain, classname)
    local cid = mono_findClass(domain, classname)
    if cid == nil then
      print("Class '" .. classname .. "' not found in domain '" .. domain .. "'.")
      return
    end
    local instances = mono_class_findInstancesOfClassListOnly(cid)
    if instances == nil then
      print("No Instances Found")
      return
    end
    for _, instance in ipairs(instances) do
      print(string.format("valid instance found at: 0x%X", instance))
    end
  end

  function mono_printInstancesWithValue(domain, classname, offset, datatype, targetamount)
    local instances = mono_getInstancesWithValue(domain, classname, offset, datatype, targetamount)
    if instances == nil or #instances == 0 then
      print("No Instances Found")
      return
    end
    for _, instance in ipairs(instances) do
      print(string.format("Instance with value %s found at: 0x%X", tostring(targetamount), instance))
    end
  end

  function mono_getInstancesWithValue(domain, classname, offset, datatype, targetamount)
    local cid = mono_findClass(domain, classname)
    if cid == nil then
      print("Class '" .. classname .. "' not found in domain '" .. domain .. "'.")
      return nil
    end
    local fields = mono_class_enumFields(cid)
    if fields == nil then
      print("No fields Found")
      return nil
    end
    local instances = mono_class_findInstancesOfClassListOnly(cid)
    if instances == nil then
      print("No Instances Found")
      return nil
    end
    local retlist = {}
    for _, instance in ipairs(instances) do
      local x = readByType(instance, offset, datatype)
      if x == targetamount then
        retlist[#retlist + 1] = instance
      end
    end
    return retlist
  end

  function mono_writeToAllInstances(domain, classname, offset, datatype, newvalue)
    local cid = mono_findClass(domain, classname)
    if cid == nil then
      print("Class '" .. classname .. "' not found in domain '" .. domain .. "'.")
      return
    end
    local fields = mono_class_enumFields(cid)
    if fields == nil then
      print("No fields Found")
      return
    end
    local instances = mono_class_findInstancesOfClassListOnly(cid)
    if instances == nil then
      print("No Instances Found")
      return
    end
    for _, instance in ipairs(instances) do
      writeByType(instance, offset, datatype, newvalue)
      print(string.format("Wrote to instance of '%s' at: 0x%X", classname, instance))
    end
  end

  function mono_reWriteToAllInstances(domain, classname, offset, datatype, targetamount, newvalue)
    local instances = mono_getInstancesWithValue(domain, classname, offset, datatype, targetamount)
    if instances == nil or #instances == 0 then
      print("No Instances Found")
      return
    end
    for _, instance in ipairs(instances) do
      writeByType(instance, offset, datatype, newvalue)
      print(string.format("Rewrote instance with target value %s at: 0x%X", tostring(targetamount), instance))
    end
  end

  function mono_copyValueToAllInstances(domain, classname, targetInstance, offset, datatype)
    local cid = mono_findClass(domain, classname)
    if not cid then
      print("Class '" .. classname .. "' not found in domain '" .. domain .. "'.")
      return
    end
    local instances = mono_class_findInstancesOfClassListOnly(cid)
    if not instances or #instances == 0 then
      print("No instances of class '" .. classname .. "' found.")
      return
    end
    local targetStr = string.format("0x%X", targetInstance)
    local value = readByType(targetInstance, offset, datatype)
    print("Value read from target instance (" .. targetStr .. ") at offset " .. offset .. ": " .. tostring(value))
    for _, instance in ipairs(instances) do
      if instance ~= targetInstance then
        local instanceStr = string.format("0x%X", instance)
        writeByType(instance, offset, datatype, value)
        print("Wrote value to instance: " .. instanceStr)
      end
    end
  end

  function compareArrays(arr1, arr2)
    local unique1 = {}
    local unique2 = {}
    local lookup1 = {}
    for _, item in ipairs(arr1) do
      lookup1[item] = true
    end
    local lookup2 = {}
    for _, item in ipairs(arr2) do
      lookup2[item] = true
    end
    for _, item in ipairs(arr1) do
      if not lookup2[item] then
        table.insert(unique1, item)
      end
    end
    for _, item in ipairs(arr2) do
      if not lookup1[item] then
        table.insert(unique2, item)
      end
    end
    return unique1, unique2
  end

  function printArray(arr, title)
    print(title)
    for _, item in ipairs(arr) do
      print("  " .. tostring(item))
    end
  end

  function mono_offsetChangeComparer(domain, classname, offset, datatype, value)
    local array1 = mono_getInstancesWithValue(domain, classname, offset, datatype, value) or {}
    print("First scan completed. Found " .. #array1 .. " instances.")
    messageDialog("Press OK for second scan", mtInformation, mbOK)
    local array2 = mono_getInstancesWithValue(domain, classname, offset, datatype, value) or {}
    print("Second scan completed. Found " .. #array2 .. " instances.")
    local uniqueToArray1, _ = compareArrays(array1, array2)
    if #uniqueToArray1 > 0 then
      printArray(uniqueToArray1, "Changed instances:")
    else
      print("No difference has been found.")
    end
  end

  -- ============================================================
  -- This Entire Next Section is credits to panraven
  -- ============================================================

  local EMPTY = -1

  function AOBScanEx(aob, s, e, bAllResult, reuseMS, p, a, n, pb)
    local p, a, n, s, e = p or '+X*W', a or fsmNotAligned, n or '0', s or 0x0, e or 0xffffffffffffffff
    reuseMS = type(reuseMS) == 'userdata' and reuseMS.ClassName:lower():find'scan' and reuseMS
    local ms, result = reuseMS or pb and createMemScan(pb) or createMemScan()
    ms.OnlyOneResult = not bAllResult
    if ms.OnlyOneResult then
      ms.firstScan(soExactValue, vtByteArray, nil, aob, nil, s, e, p, a, n, true, false, false, false)
      ms.waitTillDone()
      local r = ms.Result
      if type(r) == 'number' and r ~= 0 then result = r end
    else
      local fl = createFoundList(ms)
      ms.firstScan(soExactValue, vtByteArray, nil, aob, nil, s, e, p, a, n, true, false, false, false)
      ms.waitTillDone()
      fl.initialize()
      if fl.getCount() > 0 then
        result = {}
        for i = 1, fl.getCount() do result[i] = tonumber(fl.getAddress(i - 1), 16) end
      end
      fl.destroy()
    end
    if not reuseMS then ms.destroy() end
    return result
  end

  function getPidContext()
    local p, pid, now = _pidContext, getOpenedProcessID(), os.clock()
    if now > p.reset then
      p.reset = now + 60
      local ps = getProcessList()
      for k, v in pairs(p) do
        if type(k) == 'number' and (not ps[k] or ps[k] ~= v[1]) then p[k] = nil end
      end
    end
    if now > p.now and not readInteger(process) then
      return {}
    elseif p[pid] and now < p.now and p.pid == pid and p.process == process then
      return p[pid][2]
    elseif not readInteger(process) then
      return {}
    end
    p.now, p.pid, p.process = now + 3, pid, process
    if not p[pid] or p[pid][1] ~= process then
      local px = enumModules()[1]
      p[pid] = { process, { PID = pid, PROCESS = process, ExeBase = px.Address, ExeFile = px.PathToFile, ExeSize = getModuleSize(process) } }
    end
    return p[pid][2]
  end

  function s2aob(s)
    return s:gsub('.', function(c) return string.format(' %02X', c:byte()) end):sub(2)
  end

  function toInt(n)
    return type(n) == 'number' and math.tointeger(n)
  end

  function makeKey(target, hint)
    return string.format('%x->%x', hint, target)
  end

  function makeTrampoline(from, target, hint, t)
    local diff = from - hint
    if diff > -0x7ffffffb and diff < 0x80000005 then
      local bs, r = string.pack('I6I8', 0x25ff, target), {}
      for c in bs:gmatch'.' do r[1 + #r] = c:byte() end
      fullAccess(from, 64)
      local x = writeBytes(from, r)
      local rs = readBytes(from, 14, true)
      if rs and byteTableToString(rs) == bs then
        t[makeKey(target, hint)] = { from, target }
        return from
      else
        return nil, 'fail write bytes'
      end
    end
  end

  function GetTrampoline(target, hint, noNewAlloc, nearCavePatterns)
    if not toInt(target) or not toInt(hint) then return nil end
    local p = getPidContext()
    p.Trampoline = p.Trampoline or {}
    local key = makeKey(target, hint)
    local t, tcnt, diff = p.Trampoline, 0
    if t[key] then return t[key][1] end

    if not noNewAlloc and nearCavePatterns then
      local cs, ms = nearCavePatterns, createMemScan()
      for i = 1, #cs do
        local aob, ofs = unpack(cs[i])
        local found = AOBScanEx(aob, hint - 0x7fff0000, hint + 0x7fff0000, false, ms)
        if found and makeTrampoline(found + ofs, target, hint, t) then
          t[found + ofs] = target
          ms.Destroy()
          return found + ofs
        end
      end
      ms.Destroy()
    end

    for from, to in pairs(t) do
      if to == EMPTY and makeTrampoline(from, target, hint, t) then
        t[from] = target
        return from
      end
    end

    if not noNewAlloc then
      local addr = allocateMemory(0x1000, hint)
      diff = addr and addr - hint
      if not diff or diff <= -0x7ffffffb or diff >= 0x7ffff005 then
        if addr then deAlloc(addr) end
        return nil, 'fail allocate trampoline'
      end
      p.TrmpAllocCnt = not p.TrmpAllocCnt and 1 or p.TrmpAllocCnt + 1
      for i = 0, 255 do t[addr + i * 16] = EMPTY end
      return GetTrampoline(target, hint, true)
    end
  end

  function panraven()
    if not _customJumpCall then
      _pidContext = _pidContext or { now = os.clock() + 3; reset = os.clock() + 60 }

      local function pf(...) if indebug then print(string.format(...)) end end

      getPidContext()

      if _customJumpCall then
        _customJumpCall = nil, unregisterAssembler(_customJumpCall)
      end

      indebug = true
      _customJumpCall = registerAssembler(function(addr, inst)
        local force, target, nearCave, isJmp, forceShort, forceNear, forceLong =
          inst:match'^%s*[jJ][mM][pP]!(%a*)%s+([^:;]+)%s*(.-)%s*$'
        if target then isJmp = true else
          force, target, nearCave = inst:match'^%s*[cC][aA][lL][lL]!(%a*)%s+([^:;]+)%s*(.-)%s*$'
        end

        if not target then return end

        local nearCavePatterns
        if nearCave:len() > 0 then
          local nc, cs, i, tag, _ = nearCave:sub(2), {}, 0
          local pat = '^%s*([%x%?][%x%?]?)(%s*|?[|%*]?|?)'
          for aob in nc:gmatch'%s*([^;]+)%s*' do
            i = i + 1
            local as, nxt, ofs, tmp, foundOfs = {}, 0, 1, aob
            if aob:sub(1, 1) == '|' then foundOfs, aob = 0, aob:sub(2) end
            while aob:find(pat, nxt + 1) do
              _, nxt, as[1 + #as], tag = aob:find(pat, nxt + 1)
              if tag:find'^%s*%*' then
                as[#as] = (as[#as] .. ' '):rep(14)
                ofs = ofs + 13
                if tag:find'|' then
                  if foundOfs then foundOfs = true break else foundOfs = ofs end
                end
              end
              if tag:find'^%s*|' then
                if foundOfs then foundOfs = true break else foundOfs = ofs end
                if tag:find'%*' then foundOfs = false break end
              end
              ofs = ofs + 1
            end

            if foundOfs == true then
              return nil, 'multiple "|" jmp ofs on aob #' .. i .. ': ' .. tmp
            elseif foundOfs == false then
              return nil, '"|*" pattern not allowed, aob #' .. i .. ': ' .. tmp
            end

            ofs = foundOfs or 0
            if #as > 0 then
              cs[1 + #cs] = { table.concat(as, ' '):gsub('%s+', ' '), ofs }
            end
          end
          nearCavePatterns = cs
        end

        target = target and target:len() > 1 and GetAddressSafe(target)

        if target and force:len() > 1 then
          force = force:lower()
          if force == 'short' then forceShort = true
          elseif force == 'near' then forceNear = true
          elseif force == 'long' then forceLong = true
          else target = nil end
        end

        if not target then
          return
        else
          local cmd = isJmp and { 0xeb, 0xe9, 0x25ff } or { 0xe8, 0xe8, 0x08eb0000000215ff }
          local diff, r, bs = target - addr, {}
          if isJmp and (forceShort or not forceNear and not forceLong) and diff > -0x7e and diff < 0x82 then
            bs = string.pack('Bb', cmd[1], diff - 2)
          elseif not targetIs64Bit() or not forceLong and diff > -0x7ffffffb and diff < 0x80000005 then
            bs = string.pack('Bi4', cmd[2], diff - 5)
          elseif not forceNear or addr < 0x1000 then
            if isJmp then
              bs = string.pack('I6I8', cmd[3], target)
            else
              bs = string.pack('I8I8', cmd[3], target)
            end
          elseif diff <= -0x7ffffffb or diff >= 0x80000005 then
            local trmp, errmsg = GetTrampoline(target, addr, nil, nearCavePatterns)
            if not trmp then return nil, (errmsg or '!') .. ', no trampoline:' .. inst end
            bs = string.pack('Bi4', cmd[2], trmp - addr - 5)
          end
          if bs then
            for c in bs:gmatch'.' do r[1 + #r] = c:byte() end
            return r
          end
        end
      end)
    end
  end

  -- ============================================================
  -- Register Lua function highlights
  -- ============================================================

  registerLuaFunctionHighlight("help")
  registerLuaFunctionHighlight("startTable")
  registerLuaFunctionHighlight("setAddressListPicture")
  registerLuaFunctionHighlight("addCompactMenu")
  registerLuaFunctionHighlight("cycleFullCompact")
  registerLuaFunctionHighlight("checkUpdate")
  registerLuaFunctionHighlight("resetClick")
  registerLuaFunctionHighlight("panraven")
  registerLuaFunctionHighlight("writeByType")
  registerLuaFunctionHighlight("readByType")
  registerLuaFunctionHighlight("deleteStructures")
  registerLuaFunctionHighlight("generateCustomPointerChainScript")
  registerLuaFunctionHighlight("ensureMono")
  registerLuaFunctionHighlight("mono_invoker")
  registerLuaFunctionHighlight("mono_invokeAll")
  registerLuaFunctionHighlight("mono_getInstancesWithValue")
  registerLuaFunctionHighlight("mono_printInstances")
  registerLuaFunctionHighlight("mono_printInstancesWithValue")
  registerLuaFunctionHighlight("mono_copyValueToAllInstances")
  registerLuaFunctionHighlight("mono_writeToAllInstances")
  registerLuaFunctionHighlight("mono_reWriteToAllInstances")
  registerLuaFunctionHighlight("mono_name_getStaticFieldValue")
  registerLuaFunctionHighlight("mono_offsetChangeComparer")
end
