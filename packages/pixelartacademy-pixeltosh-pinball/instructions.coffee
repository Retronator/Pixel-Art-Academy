AE = Artificial.Everywhere
LOI = LandsOfIllusions
PAA = PixelArtAcademy
Pinball = PAA.Pixeltosh.Programs.Pinball

class Pinball.Instructions
  class @Instruction extends PAA.Pixeltosh.Instructions.Instruction
    @getPinball: ->
      return unless os = PAA.PixelPad.Apps.Pixeltosh.getOS()
      program = os.activeProgram()
      return unless program instanceof Pinball
      program
      
    getPinball: -> @constructor.getPinball()
    
  class @InvalidPlayfield extends @Instruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.InvalidPlayfield"
    
    @message: -> """
      Oh no, the playfield seems to be invalid! Do you have any overlapping holes, perhaps?
    """
      
    @activeConditions: ->
      return unless pinball = @getPinball()
      
      # Show when the playfield doesn't have a valid shape.
      return unless playfield = pinball.sceneManager()?.getPartOfType Pinball.Parts.Playfield
      return unless shape = playfield.shape()
      not shape.geometryData.indexBufferArray.length
    
    @initialize()
    
    faceClass: -> PAA.Pixeltosh.Instructions.FaceClasses.OhNo
  
  class @FlatPlayfield extends @Instruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.FlatPlayfield"
    
    @message: -> """
      Oh no, the playfield is flat! You have to angle it to more than 0 degrees in Settings.
    """
    
    @activeConditions: ->
      return unless pinball = @getPinball()
      
      # Show when the playfield's angle is 0.
      return unless playfield = pinball.sceneManager()?.getPartOfType Pinball.Parts.Playfield
      playfield.data().angleDegrees is 0
    
    @initialize()
    
    faceClass: -> PAA.Pixeltosh.Instructions.FaceClasses.OhNo
  
  class @SavePinballMachine extends @Instruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.SavePinballMachine"

    @message: -> """
      Your mechanical pinball machine is now complete. It's time to enter the electro-mechanical era with flippers!
 
      Use the File menu to save the current version of your machine.
    """

    @initialize()
    
    constructor: ->
      super arguments...
      
      # Activate only when pinball has been closed first so we
      # don't immediately show the instruction upon adding a gate.
      @pinballWasClosed = new ReactiveField false
      
      @_pinballClosedAutorun = Tracker.autorun (computation) =>
        return unless PAA.LearnMode.PixelArtFundamentals.Fundamentals.Goals.Pinball.DuplicateProject.active()
        
        return if @getPinball()
        computation.stop()
        
        @pinballWasClosed true
    
    destroy: ->
      @_pinballClosedAutorun.stop()
      
    activeConditions: ->
      return unless pinball = @getPinball()

      # Show during the duplicate project task.
      return unless PAA.LearnMode.PixelArtFundamentals.Fundamentals.Goals.Pinball.DuplicateProject.active()
      
      # Only show after pinball was closed.
      return unless @pinballWasClosed()
      
      # Hide the instruction while the player is naming the machine.
      return if pinball.os.interface.getView PAA.Pixeltosh.OS.Interface.InputDialog
      
      # Show when the project doesn't have a name yet.
      return unless project = pinball.projectDocument()
      not project.name

  class @DuplicatePinballMachine extends @Instruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.DuplicatePinballMachine"

    @message: -> """
      In the File menu, use the Duplicate action to start a version with a modified layout.
    """

    @activeConditions: ->
      return unless pinball = @getPinball()

      # Show during the duplicate project task.
      return unless PAA.LearnMode.PixelArtFundamentals.Fundamentals.Goals.Pinball.DuplicateProject.active()
      
      # Hide the instruction while the player is duplicating the machine.
      return if pinball.os.interface.getView PAA.Pixeltosh.OS.Interface.InputDialog
      
      # Show after the project has a name.
      return unless project = pinball.projectDocument()
      project.name

    @initialize()
    
  class @RemoveGobbleHoles extends @Instruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.RemoveGobbleHoles"

    @message: -> """
      Now that we have bumpers to score points, delete the gobble holes to clear the surface for playing with flippers.
    """

    @activeConditions: ->
      return unless @getPinball()
      
      # Show during the remove gobble holes task.
      PAA.LearnMode.PixelArtFundamentals.Fundamentals.Goals.Pinball.RemoveGobbleHoles.active()

    @initialize()

  class @OnlyLeftFlippers extends @Instruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.OnlyLeftFlippers"

    @message: -> """
      To turn a left flipper into a right one, select it and choose the Flip action from the Part menu.
    """

    @activeConditions: ->
      return unless pinball = @getPinball()

      # Wait until the player finishes placing the part before suggesting the Flip action.
      return if pinball.editorManager()?.draggingPart()

      # Suggest flipping when at least two flippers are placed and both are still left ones.
      return unless flippers = pinball.sceneManager()?.getPartsOfType Pinball.Parts.Flipper
      return unless flippers.length >= 2
      
      _.every flippers, (flipper) => not flipper.data().flipped
      
    @completedConditions: ->
      return unless pinball = @getPinball()
      
      # The goal is achieved when there is a flipper on the board that has been flipped.
      return unless flippers = pinball.sceneManager()?.getPartsOfType Pinball.Parts.Flipper
      _.some flippers, (flipper) => flipper.data().flipped

    @initialize()

  class @InvalidPartInstruction extends @Instruction
    @invalidPart: -> throw new AE.NotImplementedException "Invalid part instruction must determine the invalid part."
    
    @activeConditions: -> @invalidPart()
    
    faceClass: -> PAA.Pixeltosh.Instructions.FaceClasses.OhNo
    
    message: ->
      templateMessage = super arguments...
      
      return unless invalidPart = @constructor.invalidPart()
      
      templateMessage.replace "%%partName%%", invalidPart.fullName()
  
  class @InvalidPartRequiringACore extends @InvalidPartInstruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.InvalidPartRequiringACore"

    @message: -> """
      Oh no, the %%partName%% seems to be invalid! Does it have at least a 3x3 area colored in?
    """
    
    @invalidPart: ->
      return unless pinball = @getPinball()
      
      partClassesRequiringACore = [
        Pinball.Parts.BallTrough
        Pinball.Parts.GobbleHole
      ]
      
      parts = []
      
      # If the parts view is open, we can determine if the part is OK before it is placed on the playfield.
      if partsView = pinball.os.interface.getView Pinball.Interface.Parts
        parts.push part for part in partsView.parts when part.constructor in partClassesRequiringACore
      
      # Even if the parts view is not open, make sure all parts
      # have their shape (parts view might not even be unlocked yet).
      for partClass in partClassesRequiringACore
        continue unless part = pinball.sceneManager()?.getPartOfType partClass
        parts.push part
        
      for part in parts
        continue unless shape = part.shape()
        return part if shape instanceof Pinball.Part.Avatar.Box
        
      null
      
    @initialize()
  
  class @InvalidPart extends @InvalidPartInstruction
    @id: -> "PixelArtAcademy.Pixeltosh.Programs.Pinball.Instructions.InvalidPart"
    
    @message: -> """
      Oh no, the %%partName%% seems to be invalid! Did you draw anything for it?
    """
    
    @invalidPart: ->
      return unless pinball = @getPinball()
     
      parts = _.clone pinball.sceneManager().parts()
      
      # If the parts view is open, we can determine if the part is OK before it is placed on the playfield.
      if partsView = pinball.os.interface.getView Pinball.Interface.Parts
        parts.push partsView.parts...

      for part in parts
        continue unless part.pixelArtEvaluation()
        return part unless part.shape()
      
      null
    
    @initialize()
