AE = Artificial.Everywhere
AB = Artificial.Babel
AM = Artificial.Mirage
LOI = LandsOfIllusions
PAA = PixelArtAcademy
IL = Illustrapedia

StudyPlan = PAA.PixelPad.Apps.StudyPlan

class StudyPlan.Blueprint extends AM.Component
  @id: -> 'PixelArtAcademy.PixelPad.Apps.StudyPlan.Blueprint'
  @register @id()
  
  constructor: (@studyPlan) ->
    super arguments...

    # Prepare all reactive fields.
    @camera = new ReactiveField null
    @mouse = new ReactiveField null
    @bounds = new AE.Rectangle
    @mapBoundingRectangle = new AE.Rectangle
    @$blueprint = new ReactiveField null
    @dragBlueprint = new ReactiveField false
    
    @_goalNameTileHeightsCache = {}

  onCreated: ->
    super arguments...
    
    @display = LOI.adventure.interface.display

    # Initialize components.
    @camera new @constructor.Camera @
    @mouse new @constructor.Mouse @
    
    # Update bounds of the blueprint.
    @autorun =>
      # Depend on app's actual (animating) size.
      pixelPadSize = @studyPlan.os.pixelPad.animatingSize()
      scale = @display.scale()
      
      # Resize the back buffer to canvas element size, if it actually changed.
      newSize =
        width: pixelPadSize.width * scale
        height: pixelPadSize.height * scale
      
      # Bounds are reported in window pixels as well.
      @bounds.width newSize.width
      @bounds.height newSize.height
    
    @goalsData = new AE.LiveComputedField =>
      return unless @studyPlan.ready()
      return unless goalsData = @studyPlan.state 'goals'
      
      # We only care about connections to minimize reactivity.
      minimalGoalsData = {}
      
      for goalId, goalData of goalsData
        minimalGoalsData[goalId] = _.pick goalData, ['connections']
        
      minimalGoalsData
    ,
      EJSON.equals

    @goalHierarchy = new AE.LiveComputedField =>
      return unless goalsData = @goalsData()
      
      Tracker.nonreactive => new StudyPlan.GoalHierarchy @, goalsData
    
    @roadTileMapComponent = new @constructor.TileMap noBlueprint: true
    
    # Create goal components and connections.
    @_goalComponentsById = {}
    
    @goalIds = new AE.LiveComputedField =>
      return unless @studyPlan.ready()
      return unless goalsData = @studyPlan.state 'goals'
      goalIds = _.keys goalsData
      goalIds.sort()
      goalIds
    ,
      EJSON.equals

    @goalComponentsById = new AE.LiveComputedField =>
      return unless newGoalIds = @goalIds()
      previousGoalComponents = _.values @_goalComponentsById
      
      for goalId in newGoalIds
        goalComponent = @_goalComponentsById[goalId]

        if goalComponent
          _.pull previousGoalComponents, goalComponent

        else
          unless PAA.Learning.Goal.getClassForId goalId
            console.warn "Unrecognized goal present in study plan.", goalId
            continue
      
          goalComponent = new @constructor.Goal @, goalId
          @_goalComponentsById[goalId] = goalComponent

      # Destroy all components that aren't present any more.
      for unusedGoalComponent in previousGoalComponents
        goalId = unusedGoalComponent.goalId
        delete @_goalComponentsById[goalId]

      @_goalComponentsById
    
    # Support animating pathway reveal.
    @_animationRestarting = false
    @_pendingAnimationsCount = new ReactiveField 0
    @_animateTimeouts = []
    @_revealedPathways = []
    @initialRevealCompleted = new ReactiveField false
    @revealAnimating = new ReactiveField false
    
    @readyToAnimate = new ComputedField =>
      return if @studyPlan.handlingProgression() or @studyPlan.showProgression()
      return unless @roadTileMapComponent.isRendered()
      
      goalComponentsById = @goalComponentsById()
      for goalId, goalComponent of goalComponentsById
        return unless goalComponent.isRendered()
        
      true
      
    # Reveal initial pathways.
    goalHierarchy = null
    
    @autorun (computation) =>
      return unless @readyToAnimate()
      return unless goalHierarchy = @goalHierarchy()
      goalHierarchy.roadTileMap()
      return if @_animationRestarting
      
      # Restart all animations. Wait for the current ones to cancel.
      @revealAnimating true
      @_animationRestarting = true
      Meteor.clearTimeout timeout for timeout in @_animateTimeouts
      @_animateTimeouts = []
      @_revealedPathways = []
      @_pointsWaitingToBeRevealed = []
      @$blueprint()?.removeClass 'animating'
      
      Tracker.nonreactive =>
        Tracker.autorun (computation) =>
          return if @_pendingAnimationsCount()
          computation.stop()
          @_animationRestarting = false
          
          # Wait for the tilemap to be reset.
          Tracker.afterFlush =>
            # Reveal the starting point.
            @_animateTimeouts.push Meteor.setTimeout =>
              for rootGoalNode in goalHierarchy.rootGoalNodes
                @revealPoint rootGoalNode.entryPoint
            
              # Animate unrevealed tasks and goals.
              @_animateTimeouts.push Meteor.setTimeout =>
                @$blueprint().addClass 'animating'
                camera = @camera()
                
                # Prepare for adding revealed tasks.
                @_revealedState = StudyPlan.state('revealed') or {}
                @_revealedState.taskIds ?= []
                @_revealedState.goalIds ?= []
                
                for point in @_pointsWaitingToBeRevealed
                  # Center camera slightly to the right of the point if we're not close enough.
                  mapPosition = @constructor.TileMap.mapPosition point.globalPosition
                  mapPosition.x += 50
                  origin = camera.origin()
                  camera.setOrigin mapPosition if Math.abs(mapPosition.x - origin.x) > 100 or Math.abs(mapPosition.y - origin.y) > 100
                  
                  await @revealPoint point, true
                  
                # Save the new revealed state.
                StudyPlan.state 'revealed', @_revealedState
                  
                @initialRevealCompleted true
                @revealAnimating false
              ,
                if @initialRevealCompleted() or not StudyPlan.isAnythingRevealed() then 30 else 1000
            ,
              if StudyPlan.isAnythingRevealed() then 0 else 1000

    # Calculate total bounding rectangle of the map.
    @autorun (computation) =>
      mapBoundingRectangle = new AE.Rectangle
      
      if goalComponentsById = @goalComponentsById()
        if selectedGoalId = @studyPlan.selectedGoalId()
          mapBoundingRectangle = goalComponentsById[selectedGoalId].mapBoundingRectangle
        
        else
          for goalId, goalComponent of goalComponentsById
            mapBoundingRectangle.union goalComponent.mapBoundingRectangle
          
      @mapBoundingRectangle.copy mapBoundingRectangle

    # Handle blueprint dragging.
    @autorun (computation) =>
      return unless @dragBlueprint()

      newDisplayCoordinate = @mouse().displayCoordinate()
      cameraScale = @camera().scale()

      dragDelta =
        x: (@dragStartDisplayCoordinate.x - newDisplayCoordinate.x) / cameraScale
        y: (@dragStartDisplayCoordinate.y - newDisplayCoordinate.y) / cameraScale

      @dragStartDisplayCoordinate = newDisplayCoordinate

      @camera().offsetOrigin dragDelta

  onRendered: ->
    super arguments...

    # DOM has been rendered, initialize.
    $blueprint = @$('.pixelartacademy-pixelpad-apps-studyplan-blueprint')
    @$blueprint $blueprint

  onDestroyed: ->
    super arguments...

    @camera().stopAnimating()
    @goalsData.stop()
    @goalIds.stop()
    @goalComponentsById.stop()
    
    @goalHierarchy()?.destroy()
    @goalHierarchy.stop()
  
  getGoalNameTileHeight: (goalId) ->
    return 1 unless @isRendered()
    goalComponentsById = @goalComponentsById()

    if goalComponent = goalComponentsById[goalId]
      height = goalComponent.nameTileHeight()
      @_goalNameTileHeightsCache[goalId] = height
    
    @_goalNameTileHeightsCache[goalId] or 1
    
  revealPoint: (point, animate) ->
    # We need to check if we can reveal tasks.
    if (taskPoint = point.taskPoint) and point is taskPoint.entryPoint
      animationOptions = {animate, stopAnimation: => @_animationRestarting}
      
      goalComponentsById = @goalComponentsById()
      goalComponent = goalComponentsById[point.goalNode.goalId]
      
      if taskPoint.task
        # See if we need to open the gate.
        if taskPoint.task.requiredInterests() and taskPoint.task.hasRequiredInterests()
          goalComponent.tileMapComponent.openGate taskPoint.localPosition.x - 1, taskPoint.localPosition.y + 2
          
        # See if we need to activate the task.
        if taskPoint.task.active()
          goalComponent.tileMapComponent.activateBuilding taskPoint.localPosition.x, taskPoint.localPosition.y
          
        # See if we need to reveal task tiles.
        if taskPoint.task.completed()
          # If we're not animating, don't continue to unrevealed tasks.
          unless StudyPlan.isTaskRevealed(taskPoint.task.id()) or animate
            @_pointsWaitingToBeRevealed.push point
            return
            
          @_pendingAnimationsCount @_pendingAnimationsCount() + 1
          
          await goalComponent.tileMapComponent.revealTask taskPoint, animationOptions
          
          if animate
            # Mark that the task was revealed.
            @_revealedState.taskIds.push taskPoint.task.id()
          
          @_pendingAnimationsCount @_pendingAnimationsCount() - 1
          return if @_animationRestarting

        else
          # We can't continue unless the task is completed.
          return
        
      else if taskPoint.endTask
        goalId = taskPoint.goalNode.goalId
        
        # See if we need to reveal the end task tiles.
        if taskPoint.goalNode.goal.completed()
          # If we're not animating, don't continue to unrevealed goals.
          unless StudyPlan.isGoalRevealed(goalId) or animate
            @_pointsWaitingToBeRevealed.push point
            return
            
          @_pendingAnimationsCount @_pendingAnimationsCount() + 1
          
          await goalComponent.tileMapComponent.revealTask taskPoint, animationOptions
          
          if animate
            # Mark that the goal was revealed.
            @_revealedState.goalIds.push goalId
          
          @_pendingAnimationsCount @_pendingAnimationsCount() - 1
          return if @_animationRestarting
  
          # See if we need to raise a flag.
          if taskPoint.goalNode.goal.completed()
            goalComponent.tileMapComponent.setFlag taskPoint.localPosition.x, taskPoint.localPosition.y, true
        
        return unless taskPoint.goalNode.goal.completed()
        
    return if @_animationRestarting
    @_revealPathwaysFrom point, animate
    
  _revealPathwaysFrom: (origin, animate) ->
    revealPromises = [] if animate
    
    outgoingPathways = [origin.outgoingPathways...]
    
    if (taskPoint = origin.taskPoint) and origin is taskPoint.entryPoint
      outgoingPathways.push origin.taskPoint.outgoingPathways...
      
    for pathway in outgoingPathways when pathway not in @_revealedPathways
      @_revealedPathways.push pathway
      
      if animate
        do (pathway) =>
          revealPromises.push new Promise (resolve) =>
            @_animateTimeouts.push Meteor.setTimeout =>
              await @_revealPathway pathway, true
              resolve()
        
      else
        @_revealPathway pathway
        
    Promise.all revealPromises if animate
        
  _revealPathway: (pathway, animate) ->
    @_pendingAnimationsCount @_pendingAnimationsCount() + 1
    
    animationOptions = {animate, stopAnimation: => @_animationRestarting}
    
    if pathway.goalNode
      goalComponentsById = @goalComponentsById()
      goalComponent = goalComponentsById[pathway.goalNode.goalId]
      await goalComponent.tileMapComponent.revealPathway pathway, animationOptions
      
    else
      await @roadTileMapComponent.revealPathway pathway, _.extend {useGlobalPositions: true}, animationOptions
    
    @_pendingAnimationsCount @_pendingAnimationsCount() - 1
    return if @_animationRestarting
    
    @revealPoint pathway.endPoint, animate
  
  renderRoadTileMapComponent: ->
    @roadTileMapComponent.renderComponent @currentComponent()
    
  goalComponents: ->
    _.values @goalComponentsById()
  
  renderGoalComponent: ->
    goalComponent = Template.parentData()
    goalComponent.renderComponent @currentComponent()
    
  goalNodeForGoalComponent: ->
    goalComponent = @currentData()
    
    return unless goalHierarchy = @goalHierarchy()
    
    goalHierarchy.goalNodesById[goalComponent.goalId]

  originStyle: ->
    camera = @camera()
    originInWindow = camera.transformCanvasToWindow x: 0, y: 0

    transform: "translate3d(#{originInWindow.x}px, #{originInWindow.y}px, 0)"

  startDragBlueprint: ->
    @camera().stopAnimating()

    # Dragging of blueprint needs to be handled in display coordinates since the canvas ones should technically stay
    # the same (the whole point is for the same canvas coordinate to stay under the mouse as we move it around).
    @dragStartDisplayCoordinate = @mouse().displayCoordinate()
    @dragBlueprint true

    # Wire end of dragging on mouse up anywhere in the window.
    $(document).on 'mouseup.pixelartacademy-pixelpad-apps-studyplan-blueprint-drag-blueprint', =>
      $(document).off '.pixelartacademy-pixelpad-apps-studyplan-blueprint-drag-blueprint'

      @dragBlueprint false

  animatingClass: ->
    'animating' if @initialRevealCompleted()
    
  draggingClass: ->
    'dragging' if @dragBlueprint()

  goalSelectedClass: ->
    'goal-selected' if @studyPlan.selectedGoalId()
  
  taskSelectedClass: ->
    'task-selected' if @studyPlan.selectedTaskId()
    
  focusGoal: (goalId) ->
    goalHierarchy = @goalHierarchy()
    goalNode = goalHierarchy.goalNodesById[goalId]
    goalPosition = goalNode.globalPosition()
    centerX = goalPosition.x + (goalNode.tileMap.minX + goalNode.tileMap.maxX) / 2
    centerY = goalPosition.y + (goalNode.tileMap.minY + goalNode.tileMap.maxY) / 2
    mapPosition = StudyPlan.Blueprint.TileMap.mapPosition centerX, centerY
    mapPosition.x += StudyPlan.GoalInfo.width / 2
    
    camera = @camera()
    camera.setOrigin mapPosition
    
  focusTask: (taskId) ->
    task = PAA.Learning.Task.getAdventureInstanceForId taskId
    goalComponentsById = @goalComponentsById()
    goalComponent = goalComponentsById[task.goal.id()]
    mapPosition = goalComponent.getMapPositionForTask taskId
    
    # Choose the focus center based on whether active goals or interests panels are open.
    camera = @camera()
    activeGoalsOpened = @studyPlan.activeGoals().opened()
    interestsOpened = @studyPlan.interests().opened()

    # Offset the camera opposite the desired task placement, using viewport dimensions in map coordinates.
    if activeGoalsOpened and interestsOpened
      mapPosition.y += camera.viewportBounds.height() * 0.4

    else if activeGoalsOpened
      mapPosition.x -= camera.viewportBounds.width() * 0.25

    else if interestsOpened
      mapPosition.x += camera.viewportBounds.width() * 0.25

    camera.animateToOrigin mapPosition

  events: ->
    super(arguments...).concat
      'mousedown': @onMouseDown
      'pointerenter .tile.building, pointerenter .tile.gate': @onPointerEnterTask
      'pointerleave .tile.building, pointerleave .tile.gate': @onPointerLeaveTask

  onMouseDown: (event) ->
    $target = $(event.target)
    return if $target.closest('.building.tile').length
    return if $target.closest('.gate.tile').length
    return if $target.closest('.goal-ui').length
    return if $target.closest('.expansion-point').length
    
    @startDragBlueprint()
    
  onPointerEnterTask: (event) ->
    tile = @currentData()
    @studyPlan.highlightTask tile.data.taskId
  
  onPointerLeaveTask: (event) ->
    @studyPlan.stopHighlightingTask()
