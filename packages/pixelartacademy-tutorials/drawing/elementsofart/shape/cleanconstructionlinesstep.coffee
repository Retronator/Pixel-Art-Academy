AM = Artificial.Mummification
LOI = LandsOfIllusions
PAA = PixelArtAcademy

TutorialBitmap = PAA.Practice.Tutorials.Drawing.Assets.TutorialBitmap

class PAA.Tutorials.Drawing.ElementsOfArt.Shape.CleanConstructionLinesStep extends TutorialBitmap.Step
  completed: ->
    return unless super arguments...
    
    # Make sure all pixels are the first ramp.
    return unless bitmapLayer = @tutorialBitmap.bitmap()?.layers[0]
    
    for x in [0...@stepArea.bounds.width]
      for y in [0...@stepArea.bounds.height]
        continue unless pixel = bitmapLayer.getPixel @stepArea.bounds.x + x, @stepArea.bounds.y + y
        return false if pixel.paletteColor?.ramp

    true

  activate: ->
    super arguments...
    
    # Automatically clean construction lines after the current stroke is done.
    Tracker.autorun (computation) =>
      bitmap = @tutorialBitmap.bitmap()
      return if bitmap.partialAction
      computation.stop()
      
      @solve()

  _createStrokeAction: ->
    bitmap = @tutorialBitmap.bitmap()
    bitmapLayer = bitmap.layers[0]
    
    pixels = []
    
    for x in [0...@stepArea.bounds.width]
      for y in [0...@stepArea.bounds.height]
        absoluteX = @stepArea.bounds.x + x
        absoluteY = @stepArea.bounds.y + y
        
        continue unless pixel = bitmapLayer.getPixel absoluteX, absoluteY
        continue unless pixel.paletteColor?.ramp
        pixels.push
          x: absoluteX
          y: absoluteY
    
    # Replace the layer pixels in this bitmap.
    return unless pixels.length
    
    new LOI.Assets.Bitmap.Actions.Stroke @tutorialBitmap.id(), bitmap, [0], pixels
  
  solve: ->
    return unless strokeAction = @_createStrokeAction()

    bitmap = @tutorialBitmap.bitmap()
    AM.Document.Versioning.executeAction bitmap, bitmap.lastEditTime, strokeAction, new Date

  drawOverlaidHints: (context, renderOptions) ->
    @_prepareColorHelp context, renderOptions
    
    bitmapLayer = @tutorialBitmap.bitmap()?.layers[0]
    
    for x in [0...@stepArea.bounds.width]
      for y in [0...@stepArea.bounds.height]
        continue unless pixel = bitmapLayer.getPixel @stepArea.bounds.x + x, @stepArea.bounds.y + y
        continue unless pixel.paletteColor?.ramp

        @_drawColorHelpForPixel context, x, y, null, null, true, renderOptions
    
    # Explicit return to avoid result collection.
    return
