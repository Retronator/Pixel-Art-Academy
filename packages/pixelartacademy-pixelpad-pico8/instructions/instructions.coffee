PAA = PixelArtAcademy

class PAA.PixelPad.Apps.Pico8.Instructions extends PAA.PixelPad.Systems.Instructions
  @id: -> 'PixelArtAcademy.PixelPad.Apps.Pico8.Instructions'
  @version: -> '0.1.0'

  @register @id()
  template: -> @constructor.id()

  @fullName: -> "PICO-8 instructions"
  @description: -> "System for displaying interface instructions in the PICO-8 app."

  @initialize()

  onRendered: ->
    # Skip rendering setup since we only have interface markings without messages.
    return
