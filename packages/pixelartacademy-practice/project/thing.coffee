AE = Artificial.Everywhere
AB = Artificial.Babel
PAA = PixelArtAcademy
LOI = LandsOfIllusions

class PAA.Practice.Project.Thing extends PAA.Practice.Thing
  # activeProjectId: ID of the project that is currently actives
  @assetsProviderClass: -> throw new AE.NotImplementedException "Project thing must specify which assets provider class creates its assets."
  
  @visible: -> throw new AE.NotImplementedException "Project thing must specify when the project becomes visible in the portfolio."
  
  @editable: -> throw new AE.NotImplementedException "Project thing must specify when the projects can be added/removed in the portfolio."

  @translations: ->
    nameAssetsProviderInstructions: "Name your project"
    assetsProviderNamePlaceholder: "Enter project name"
    defaultAssetsProviderName: "Untitled project"
    newAssetsProviderPlaceholder: "Create new project"
    editAssetsProviderInstructions: "Edit project"
    duplicateAssetsProviderInstructions: "Enter the name for the duplicate"
    deleteAssetsProviderConfirmation: "Are you sure you want to delete this project? This cannot be undone."
  
  @start: ->
    # Make sure the player doesn't have an already active project.
    throw new AE.InvalidOperationException "Profile already has an active project." if @state 'activeProjectId'
    
  @end: ->
    # Make sure the player has an active project.
    projectId = @state 'activeProjectId'
    throw new AE.InvalidOperationException "Profile does not have an active project." unless projectId
    
    # End the project.
    endTime = new Date()
    projectId = PAA.Practice.Project.documents.update projectId,
      $set:
        endTime: endTime
        lastEditTime: endTime
    
    # Remove project ID from profile's game state.
    @state 'activeProjectId', null
    
  @hasProjects: ->
    PAA.Practice.Project.documents.find(
      type: @id()
    ,
      fields:
        _id: 1
    ).count()
    
  @currentProfileHasProjects: ->
    PAA.Practice.Project.documents.find(
      type: @id()
      profileId: LOI.adventure.profileId()
    ,
      fields:
        _id: 1
    ).count()
    
  @getProjects: ->
    PAA.Practice.Project.documents.fetch
      type: @id()
    ,
      sort:
        startTime: 1
        
  @getCurrentProfileProjects: ->
    PAA.Practice.Project.documents.fetch
      type: @id()
      profileId: LOI.adventure.profileId()
    ,
      sort:
        startTime: 1
        
  @getWorkbenchInstance: ->
    situation = new LOI.Adventure.Situation location: PAA.Practice.Project.Workbench
    
    _.find situation.things(), (project) => project instanceof @
    
  @getTranslationInstance: ->
    @_translationInstance ?= Tracker.nonreactive => new @
    @_translationInstance
  
  constructor: ->
    super arguments...

    @_translationNamespace = @id()

    @_assetsProviders = {}
    
  destroy: ->
    super arguments...

    assetsProvider.destroy() for assetsProviderId, assetsProvider of @_assetsProviders

  assetsProviders: ->
    projects = PAA.Practice.Project.documents.fetch
      type: @id()
    ,
      fields:
        _id: 1
      sort:
        startTime: 1
    
    for project in projects
      @getAssetsProvider project._id

  activeAssetsProvider: ->
    return unless activeProjectId = @state 'activeProjectId'
    @getAssetsProvider activeProjectId

  getAssetsProvider: (assetsProviderId) ->
    assetsProviderClass = @constructor.assetsProviderClass()
    @_assetsProviders[assetsProviderId] ?= Tracker.nonreactive => new assetsProviderClass @, assetsProviderId
    @_assetsProviders[assetsProviderId]
    
  activateAssetsProvider: (assetsProvider) ->
    @state 'activeProjectId', assetsProvider.id()
  
  canDeactivateAssetsProvider: -> @constructor.editable()

  deactivateAssetsProvider: ->
    @constructor.end()

  createAssetsProvider: (properties = {}) ->
    if @activeAssetsProvider()
      @deactivateAssetsProvider()
      await _.waitForFlush()
    
    @constructor.start properties

  duplicateAssetsProvider: (assetsProvider, properties = {}) ->
    project = PAA.Practice.Project.documents.findOne assetsProvider.id()
    throw new AE.ArgumentException "The project to duplicate does not exist." unless project

    # Create a copy of the project with new properties.
    # Note: We also need to account for duplicating public projects.
    _.extend project, properties
    
    project._id = Random.id()
    project.profileId = LOI.adventure.profileId()
    project.lastEditTime = project.startTime = new Date()
    delete project.endTime
    delete project.publicPath
    
    project.assets = for asset in project.assets
      if asset.bitmapId
        bitmap = LOI.Assets.Bitmap.documents.findOne asset.bitmapId
        bitmap._id = Random.id()
        bitmap.profileId = project.profileId
        bitmap.historyPosition = 0
        bitmap.history = []
        bitmap.lastEditTime = project.lastEditTime

        LOI.Assets.Bitmap.documents.insert bitmap
        asset.bitmapId = bitmap._id

      asset

    PAA.Practice.Project.documents.insert project

  deleteAssetsProvider: (assetsProvider) ->
    projectId = assetsProvider.id()
    project = PAA.Practice.Project.documents.findOne projectId
    throw new AE.ArgumentException "The project to delete does not exist." unless project

    # End the project first if it is currently active.
    @constructor.end() if @constructor.state('activeProjectId') is projectId

    PAA.Practice.Project.documents.remove projectId

    # Remove bitmap documents that are no longer used by another project.
    for asset in project.assets
      if asset.bitmapId
        LOI.Assets.Bitmap.removeFully asset.bitmapId

    delete @_assetsProviders[projectId]
    Tracker.afterFlush => assetsProvider.destroy?()
    
  nameAssetsProviderInstructions: -> AB.translate(@_translationNamespace, 'nameAssetsProviderInstructions').text
  nameAssetsProviderInstructionsTranslation: -> AB.existingTranslation @_translationNamespace, 'nameAssetsProviderInstructions'

  assetsProviderNamePlaceholder: -> AB.translate(@_translationNamespace, 'assetsProviderNamePlaceholder').text
  assetsProviderNamePlaceholderTranslation: -> AB.existingTranslation @_translationNamespace, 'assetsProviderNamePlaceholder'

  defaultAssetsProviderName: -> AB.translate(@_translationNamespace, 'defaultAssetsProviderName').text
  defaultAssetsProviderNameTranslation: -> AB.existingTranslation @_translationNamespace, 'defaultAssetsProviderName'

  newAssetsProviderPlaceholder: -> AB.translate(@_translationNamespace, 'newAssetsProviderPlaceholder').text
  newAssetsProviderPlaceholderTranslation: -> AB.existingTranslation @_translationNamespace, 'newAssetsProviderPlaceholder'

  editAssetsProviderInstructions: -> AB.translate(@_translationNamespace, 'editAssetsProviderInstructions').text
  editAssetsProviderInstructionsTranslation: -> AB.existingTranslation @_translationNamespace, 'editAssetsProviderInstructions'

  duplicateAssetsProviderInstructions: -> AB.translate(@_translationNamespace, 'duplicateAssetsProviderInstructions').text
  duplicateAssetsProviderInstructionsTranslation: -> AB.existingTranslation @_translationNamespace, 'duplicateAssetsProviderInstructions'

  deleteAssetsProviderConfirmation: -> AB.translate(@_translationNamespace, 'deleteAssetsProviderConfirmation').text
  deleteAssetsProviderConfirmationTranslation: -> AB.existingTranslation @_translationNamespace, 'deleteAssetsProviderConfirmation'
  
  assetsProviderLabelCategory: -> @fullName()
