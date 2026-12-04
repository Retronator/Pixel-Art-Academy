LOI = LandsOfIllusions
PAA = PixelArtAcademy

Markup = PAA.Practice.Helpers.Drawing.Markup
InterfaceMarking = PAA.PixelPad.Systems.Instructions.InterfaceMarking

class PAA.PixelPad.Apps.Pico8.Drawer.PreviousVariantsInstruction extends PAA.PixelPad.Systems.Instructions.Instruction
  @id: -> 'PixelArtAcademy.PixelPad.Apps.Pico8.Drawer.PreviousVariantsInstruction'

  @getDrawer: ->
    return unless pico8 = PAA.PixelPad.Apps.Pico8.getApp()
    return if pico8.cartridge()
    pico8.drawer()

  @activeConditions: ->
    # Keep this instruction hidden after the player has accessed a previous variant.
    return if PAA.PixelPad.Apps.Pico8.state 'selectingPreviousCartridgeVariantWasTried'

    return unless drawer = @getDrawer()
    drawer.selectedCartridge()?.variants.length > 1

  @completedConditions: ->
    return unless drawer = @getDrawer()
    return unless selectedCartridge = drawer.selectedCartridge()
    
    # If we're not on the last variant, the player has accessed a previous variant.
    drawer.selectedCartridgeVariantIndex() < selectedCartridge.variants.length - 1

  @activeDisplayState: ->
    # Only display the circle and text beside the variant button.
    PAA.PixelPad.Systems.Instructions.DisplayStates.Hidden

  @initialize()

  onCompleted: ->
    PAA.PixelPad.Apps.Pico8.state 'selectingPreviousCartridgeVariantWasTried', true

  markup: ->
    markupStyle = InterfaceMarking.defaultStyle()
    textBase = InterfaceMarking.textBase()

    [
      interface:
        selector: '.pixelartacademy-pixelpad-apps-pico-8-drawer .previous.variant-button'
        delay: 0.2
        trackTarget: true
        bounds:
          x: -80
          y: -5
          width: 200
          height: 40
        markings: [
          line: _.extend {},
            style: markupStyle
            points: [
              x: 102, y: 5
            ,
              bezierControlPoints: [
                x: 90, y: 3
              ,
                x: 90, y: 19
              ]
              x: 99, y: 19
            ,
              bezierControlPoints: [
                x: 104, y: 19
              ,
                x: 108, y: 14
              ]
              x: 106, y: 10
            ,
              bezierControlPoints: [
                x: 105, y: 8
              ,
                x: 103, y: 6
              ]
              x: 100, y: 8
            ]
          text: _.extend {}, textBase,
            position:
              x: 89, y: 14, origin: Markup.TextOriginPosition.MiddleRight
            value: "Access other variants\nof this game."
            align: Markup.TextAlign.Right
        ]
    ]
