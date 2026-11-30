PAA = PixelArtAcademy

class PAA.Pixeltosh.Programs.Finder.Actions.Duplicate extends PAA.Pixeltosh.OS.Interface.Actions.Action
  @id: -> 'PixelArtAcademy.Pixeltosh.Programs.Finder.Actions.Duplicate'
  @displayName: -> "Duplicate"

  @initialize()

  constructor: ->
    super arguments...

    @finder = @os.getProgram PAA.Pixeltosh.Programs.Finder

  enabled: ->
    return unless fileOptions = @finder.selectedFile()?.options

    if fileOptions.duplicateEnabled
      fileOptions.duplicateEnabled()

    else
      _.isFunction fileOptions.onDuplicate

  execute: ->
    return unless @enabled()

    file = @finder.selectedFile()
    file.options.onDuplicate @os
