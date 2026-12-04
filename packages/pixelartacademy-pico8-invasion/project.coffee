AE = Artificial.Everywhere
AB = Artificial.Base
PAA = PixelArtAcademy

class PAA.Pico8.Cartridges.Invasion.Project extends PAA.Practice.Project.Thing
  # Project document fields
  # design: the design options
  #   theme: a theme ID used to provide references
  #   [entities]: an array of entity IDs added to the game
  #   lives: the player's starting number of lives
  #   postponeGameplay: whether gameplay starts immediately or waits until all invaders have spawned
  #   defender:
  #     movement: whether the defender moves horizontally, vertically, or in all 4 directions
  #     startingAlignment: where the defender appears
  #       horizontal: left, center, or right
  #       vertical: top, middle, or bottom
  #     speed: movement speed in pixels per move
  #     deathType: whether the defender disappears or explodes when hit
  #   defenderProjectiles:
  #     direction: the direction projectiles travel (up, down, left, or right)
  #     speed: movement speed in pixels per move
  #     maxCount: the maximum number of defender projectiles on screen at once
  #   invaders:
  #     formation:
  #       rows: the number of rows in the invader grid
  #       columns: the number of columns in the invader grid
  #       horizontalSpacing: horizontal spacing between invaders in pixels
  #       verticalSpacing: vertical spacing between invaders in pixels
  #       startingAlignment: where the invader formation appears
  #         horizontal: left, center, or right
  #         vertical: top, middle, or bottom
  #       spawnOrder: whether invaders appear in sequential or random order
  #       spawnDelay: seconds between spawning invaders, or 0 to spawn all at once
  #       movementType: whether invaders move individually or in unison
  #       movementOrientation: whether invaders move back and forth horizontally or vertically
  #       attackDirection: the direction invaders advance when reaching the edge of the screen
  #       horizontalSpeed: horizontal movement speed in pixels per move, or 0 for no horizontal movement
  #       verticalSpeed: vertical movement speed in pixels per move, or 0 for no vertical movement
  #       shooting:
  #         timeoutFull: shooting delay in seconds in level 1 with all invaders
  #         timeoutFullDecreasePerLevel: decrease in shooting delay per level with all invaders, in seconds
  #         timeoutEmpty: shooting delay in seconds in level 1 with the last invader
  #         variability: shooting delay randomness as a fraction (displayed as a percentage)
  #     scorePerInvader: points awarded per eliminated invader in level 1
  #     scoreIncreasePerInvaderPerLevel: additional points per eliminated invader per level
  #     deathType: whether invaders disappear or explode when hit
  #   invaderProjectiles:
  #     direction: the direction projectiles travel (up, down, left, or right)
  #     speed: movement speed in pixels per move
  #     maxCount: the maximum number of invader projectiles on screen at once
  #   shields:
  #     amount: the number of shields
  #     spacing: spacing between shields in pixels
  #     side: the side of the screen where shields are placed (top, bottom, left, or right)
  # designDocument: data related to the display of the design document
  #   [writtenUnits]: an array of unit IDs that have already been written
  @id: -> 'PixelArtAcademy.Pico8.Cartridges.Invasion.Project'
  
  @fullName: -> "Invasion game"

  @assetsProviderClass: -> @AssetsProvider

  @visible: -> LM.Design.Fundamentals.Goals.Invasion.Start.completed()

  @editable: -> LM.Design.Fundamentals.Goals.Invasion.completed()

  @initialize()

  constructor: ->
    super arguments...
    
    @pico8Cartridge = new PAA.Pico8.Cartridges.Invasion

  destroy: ->
    super arguments...
    
    @pico8Cartridge.destroy()

  content: ->
    return unless chapter = LOI.adventure.getCurrentChapter LM.Design.Fundamentals
    chapter.getContent LM.Design.Fundamentals.Content.Projects.Invasion
