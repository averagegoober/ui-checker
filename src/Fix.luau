local history = game:GetService("ChangeHistoryService")
return function(row)
    local edit = row.edit
    assert(game:GetService("RunService"):IsEdit(),"Stop playtesting before fixing.")
    local target = edit.target
    assert(row.object:IsDescendantOf(game) and target.Parent==edit.parent and
        (target==row.object or target.Parent==row.object) and target[edit.property]==edit.before,
        "Target changed. Rescan before fixing.")
    if edit.property=="CornerRadius" then
        assert(target.TopRightRadius==edit.before and target.BottomLeftRadius==edit.before
            and target.BottomRightRadius==edit.before,"Corners changed. Rescan.")
    end
    local id = history:TryBeginRecording("UICheckerFix","UI Checker - "..edit.property)
    assert(id,"Studio cannot start an undo recording. No change made.")
    local ok,err = pcall(function() target[edit.property]=edit.after end)
    history:FinishRecording(id,ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
    if not ok then error(err,0) end
end
