Utils.namespace("Heuristix");

Heuristix.MathTransforms = (function () {

    var _slope = function (pt1, pt2) {
        return (pt1.y - pt2.y) / (pt1.x - pt2.x);
    };

    var _isPointOnLine = function (pointToCheck, fromPoint, toPoint, lineThickness) {
        pointToCheck = Heuristix.Point.round(pointToCheck);
        fromPoint = Heuristix.Point.round(fromPoint);
        toPoint = Heuristix.Point.round(toPoint);
        var delta = Constants.OBJECTSELECTALLOWANCE;
    
        if (fromPoint.y === toPoint.y) { // horizontal line
            return Math.inRange(pointToCheck.y, fromPoint.y, delta) ? 
                Math.between(pointToCheck.x, Math.min(fromPoint.x, toPoint.x) - delta, Math.max(fromPoint.x, toPoint.x) + delta) : false;
        }

        if (fromPoint.x === toPoint.x) { // vertical line
            return Math.inRange(pointToCheck.x, fromPoint.x, delta) ?
                Math.between(pointToCheck.y, Math.min(fromPoint.y, toPoint.y) - delta, Math.max(fromPoint.y, toPoint.y) + delta) : false;
        }

        if (Math.abs(fromPoint.x - toPoint.x) <= 20) { // near-vertical line
            return Math.between(pointToCheck.x, Math.min(fromPoint.x, toPoint.x) - delta, Math.max(fromPoint.x, toPoint.x) + delta) ? 
                Math.between(pointToCheck.y, Math.min(fromPoint.y, toPoint.y) - delta, Math.max(fromPoint.y, toPoint.y) + delta) : false;
        }

        if (Math.between(pointToCheck.x, Math.min(fromPoint.x, toPoint.x), Math.max(fromPoint.x, toPoint.x)) &&
            Math.between(pointToCheck.y, Math.min(fromPoint.y, toPoint.y), Math.max(fromPoint.y, toPoint.y))) {
            var j, tempPoint = new Heuristix.Point(0, 0), diff;
            for (j = -lineThickness / 2; j <= lineThickness / 2; j = j + 0.5) {
                tempPoint.set({ x: pointToCheck.x + j, y: pointToCheck.y + j });

                diff = Math.abs(_slope(toPoint, tempPoint) - _slope(tempPoint, fromPoint));
                if (diff < 0.2) {
                    return true;
                }
            }
        }

        return false;
    };

    var _isPointOnPoint = function (pointToCheck, point, lineWidth) {
        var allowedDelta = lineWidth / 2 + Constants.OBJECTSELECTALLOWANCE,
            deltaX = pointToCheck.x - point.x,
            deltaY = pointToCheck.y - point.y;
        return (Math.abs(deltaX) <= allowedDelta) && (Math.abs(deltaY) <= allowedDelta);
    };

    var _isPointInRectangle = function (pointToCheck, position, size) {
        return (Math.between(pointToCheck.x, position.x, position.x + size.width) && Math.between(pointToCheck.y, position.y, position.y + size.height));
    };


    var _isPointInCircle = function (pointToCheck, centre, radius) {
        var distanceOfPointFromCentre = _distanceBetween(centre, pointToCheck);
        return (distanceOfPointFromCentre <= radius);
    };

    var _isRectangleInsideRectangle = function (rectPositionToCheck, rectSizeToCheck, containingRectPosition, containingRectSize) {
        var topLeftCorner = rectPositionToCheck,
            bottomRightCorner = new Heuristix.Point(rectPositionToCheck.x + rectSizeToCheck.width, rectPositionToCheck.y + rectSizeToCheck.height);

        return _isPointInRectangle(topLeftCorner, containingRectPosition, containingRectSize) &&
            _isPointInRectangle(bottomRightCorner, containingRectPosition, containingRectSize);
    };

    var _distanceBetween = function (fromPoint, toPoint) {
        return Math.sqrt(Math.pow(toPoint.x - fromPoint.x, 2) + Math.pow(toPoint.y - fromPoint.y, 2));
    };

    // Idea adopted from 
    // http://nerdparadise.com/tech/interview/intersectrectangles/
    var _doRectanglesOverlap = function (rect1Position, rect1Size, rect2Position, rect2Size) {
        rect1Position = Heuristix.Point.round(rect1Position);
        rect2Position = Heuristix.Point.round(rect2Position);
        rect1Size = Heuristix.Size.round(rect1Size);
        rect2Size = Heuristix.Size.round(rect2Size);

        // A - rect1, B - rect2
        var isRightEdgeOfAtoTheLeftOfLeftEdgeOfB = rect1Position.x + rect1Size.width < rect2Position.x,
            isLeftEdgeOfAtoTheRightOfRightEdgeOfB = rect1Position.x > rect2Position.x + rect2Size.width,
            isTopEdgeOfAtoTheBottomOfBottomEdgeOfB = rect1Position.y > rect2Position.y + rect2Size.height,
            isBottomEdgeOfAtoTheTopOfTopEdgeOfB = rect1Position.y + rect1Size.height < rect2Position.y,
            notOverlapping = (isRightEdgeOfAtoTheLeftOfLeftEdgeOfB || isLeftEdgeOfAtoTheRightOfRightEdgeOfB ||
                isTopEdgeOfAtoTheBottomOfBottomEdgeOfB || isBottomEdgeOfAtoTheTopOfTopEdgeOfB);

        return !notOverlapping;
    };

    var _getPointOfIntersectionBetweenLines = function (line1Pt1, line1Pt2, line2Pt1, line2Pt2) {
        line1Pt1 = Heuristix.Point.round(line1Pt1);
        line1Pt2 = Heuristix.Point.round(line1Pt2);
        line2Pt1 = Heuristix.Point.round(line2Pt1);
        line2Pt2 = Heuristix.Point.round(line2Pt2);

        var m1 = _slope(line1Pt1, line1Pt2),
            m2 = _slope(line2Pt1, line2Pt2),
            x = 0, y = 0;
    
        if (m1 === m2) { // Special case
            // TODO: Handle this
            return null;
        } else {
            // Solve for (x, y):
            // y = m1(x - x1) + y1 - Equation of line 1
            // y = m2(x - x2) + y2 - Equation of line 2
            var x1 = line1Pt1.x, y1 = line1Pt1.y, x2 = line2Pt1.x, y2 = line2Pt1.y;
            x = (m1 * x1 - m2 * x2 + y2 - y1) / (m1 - m2);
            y = m1 * (x - x1) + y1;
            return new Heuristix.Point(x, y);
        }
    };

    var _isPointOnLineSegment = function (pointToCheck, lsPoint1, lsPoint2) {
        pointToCheck = Heuristix.Point.round(pointToCheck);
        lsPoint1 = Heuristix.Point.round(lsPoint1);
        lsPoint2 = Heuristix.Point.round(lsPoint2);
    
        if (lsPoint1.y === lsPoint2.y) { // horizontal line
            return lsPoint1.y === pointToCheck.y && Math.between(pointToCheck.x, Math.min(lsPoint1.x, lsPoint2.x), Math.max(lsPoint1.x, lsPoint2.x));
        } else if (lsPoint1.x === lsPoint2.x) { // Vertical line
            return lsPoint1.x === pointToCheck.x && Math.between(pointToCheck.y, Math.min(lsPoint1.y, lsPoint2.y), Math.max(lsPoint1.y, lsPoint2.y));
        }

        var areSlopesEqual = (_slope(pointToCheck, lsPoint1) !== _slope(pointToCheck, lsPoint2)),
            isBetweenLineSegmentPoints = (Math.between(pointToCheck.x, lsPoint1.x, lsPoint2.x) && Math.between(pointToCheck.y, lsPoint1.y, lsPoint2.y));

        return areSlopesEqual && isBetweenLineSegmentPoints;
    };

    var _doLineSeqmentsIntersect = function (ls1Point1, ls1Point2, ls2Point1, ls2Point2) {
        var pointOfIntersection = _getPointOfIntersectionBetweenLines(ls1Point1, ls1Point2, ls2Point1, ls2Point2);    
        if (!pointOfIntersection) {
            return false;
        } else {
            var isPointOnLineSegment1 = _isPointOnLineSegment(pointOfIntersection, ls1Point1, ls1Point2),
                isPointOnLineSegment2 = _isPointOnLineSegment(pointOfIntersection, ls2Point1, ls2Point2);
            return isPointOnLineSegment1 && isPointOnLineSegment2;
        }
    };

    var _doesLineSegmentCutCircle = function (lsPoint1, lsPoint2, circleCenter, circleRadius) {
        // TODO: complete this logic
    }

    return {
        slope: _slope,
        isPointOnLine: _isPointOnLine,
        isPointOnPoint: _isPointOnPoint,
        isPointInRectangle: _isPointInRectangle,
        isPointInCircle: _isPointInCircle,
        isRectangleInsideRectangle: _isRectangleInsideRectangle,
        distanceBetween: _distanceBetween,
        doRectanglesOverlap: _doRectanglesOverlap,
        getPointOfIntersectionBetweenLines: _getPointOfIntersectionBetweenLines,
        isPointOnLineSegment: _isPointOnLineSegment,
        doLineSeqmentsIntersect: _doLineSeqmentsIntersect,
        doesLineSegmentCutCircle: _doesLineSegmentCutCircle
    };
})();

module.exports = Heuristix.MathTransforms;
