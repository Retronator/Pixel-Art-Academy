PAA = PixelArtAcademy
LOI = LandsOfIllusions

class Migration extends Document.PatchMigration
  name: "Remove empty Invasion documents that were never used."

  forward: (document, collection, currentSchema, newSchema) =>
    # Only remove Invasion documents if they aren't the active project in the game state document.
    gameStatesCollection = if Meteor.isClient then LOI.GameState.documents else new DirectCollection 'LandsOfIllusions.GameStates'
    activeProjectAddress = 'state.things.PixelArtAcademy.Pico8.Cartridges.Invasion.Project.activeProjectId'
    activeProjectIds = []

    gameStatesCollection.findEach
      "#{activeProjectAddress}": $exists: true
    ,
      (gameState) =>
        activeProjectIds.push _.nestedProperty gameState, activeProjectAddress

    # Matching start and last edit times indicate that the project has never been modified.
    count = 0
    collection.findEach
      _schema: currentSchema
      type: 'PixelArtAcademy.Pico8.Cartridges.Invasion.Project'
      _id: $nin: activeProjectIds
    ,
      (document) =>
        return unless document.startTime? and document.lastEditTime?
        return unless document.startTime.getTime() is document.lastEditTime.getTime()

        count += collection.remove _id: document._id

    counts = super arguments...
    counts.migrated += count
    counts.all += count
    counts

PAA.Practice.Project.addMigration new Migration()
