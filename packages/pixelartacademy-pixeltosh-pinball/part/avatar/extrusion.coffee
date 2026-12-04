AE = Artificial.Everywhere
AS = Artificial.Spectrum
AR = Artificial.Reality
AP = Artificial.Pyramid
LOI = LandsOfIllusions
PAA = PixelArtAcademy
PAE = PAA.Practice.PixelArtEvaluation
Pinball = PAA.Pixeltosh.Programs.Pinball

class Pinball.Part.Avatar.Extrusion extends Pinball.Part.Avatar.TriangleMesh
  @requiresSplines: -> true
  
  @detectShape: (pixelArtEvaluation, properties, splines) ->
    return unless splines.length

    new @ pixelArtEvaluation, properties, splines

  constructor: (@pixelArtEvaluation, @properties, @splines) ->
    super arguments...
    
    individualGeometryData = []
    
    @boundaries = []
    
    for componentSplines in @splines
      boundaries = []
      
      for spline in componentSplines
        points = @_getSplinePoints spline
        boundaries.push new AP.PolygonBoundary points
      
      @boundaries.push boundaries...

      polygon = new AP.PolygonWithHoles boundaries

      individualGeometryData.push @constructor._createExtrudedVerticesAndIndices polygon.boundaries,  -@height, 0, @properties.flipped
      individualGeometryData.push @constructor._createPolygonVerticesAndIndices polygon, 0, 1
      individualGeometryData.push @constructor._createPolygonVerticesAndIndices polygon, -@height, -1
    
    @geometryData = @constructor._mergeGeometryData individualGeometryData

  positionY: -> @properties.positionY or @height
