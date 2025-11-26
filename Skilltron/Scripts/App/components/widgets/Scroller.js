Utils.namespace("Skilltron.util");

// Scroller component purely for desktop mouse events
Skilltron.util.Scroller = (function () {
    var ScrollerClass = function (elementToScroll, config) {
        if (!elementToScroll) {
            throw "Scroller cannot be instantiated without a valid DOM element.";
        }
        if (!elementToScroll.firstChild) {
            throw "Scroller cannot be instantiated on a DOM element without a child.";
        }

        config = config || {};
        this.renderTo = elementToScroll;
        this.ctrCls = config.ctrCls || "";
        this.orientation = config.orientation || ScrollerClass.Orientations.VERTICAL;

        this.addEvent("scrollby");
        this.addEvent("scrollto");

        var privateVars = {
            scrollContainer: null,
            scroller: null,
            currPosition: 0,
            availableScrollSize: this.renderTo.firstChild.getBoundingClientRect().height,
            totalScrollSize: this.renderTo.firstChild.scrollHeight,
            _dragStartPosition: null,
            _checkAndPerformScrollFn: checkAndPerformScroll.bind(this),
            _bindDragListeners: bindDragListeners.bind(this),
            _moveScrollerOnDrag: moveScrollerOnDrag.bind(this),
            _unbindAndPerformScroll: unbindAndPerformScroll.bind(this),
            _moveScrollerOnMouseWheel: moveScrollOnMouseWheel.bind(this)

        };
        this.getPrivateVars = function () {
            return privateVars;
        };

        this.init()
    };

    Heuristix.observable.mixin(ScrollerClass);

    var checkAndPerformScroll = function (e) {
        var currPosition = this.getPrivateVars().currPosition,
            availableScrollSize = this.getPrivateVars().availableScrollSize,
            totalScrollSize = this.getPrivateVars().totalScrollSize;

        var clickPosition = this.getClickOrTouchPositionRelativeToParent(e) / availableScrollSize * 100;
        var draggerSize = 100 * availableScrollSize / totalScrollSize;

        if (clickPosition >= currPosition && clickPosition <= currPosition + draggerSize) {
            // Scroller clicked - Do nothing
        } else {
            var newPosition;
            if (clickPosition > currPosition + draggerSize) { // Scrolling down
                var maxPosition = 100 - draggerSize;
                newPosition = Math.min(maxPosition, currPosition + draggerSize);
            } else { // Scroll up
                newPosition = Math.max(0, currPosition - draggerSize);
            }

            var scrolledDistance = parseInt((newPosition - currPosition) * availableScrollSize / 100);
            // console.log("User has panned by " + scrolledDistance);
            this.updateScrollerPosition(newPosition);
            this.fire("scrollby", scrolledDistance);
            this.fire("scrollto", parseInt(newPosition * availableScrollSize / 100));
        }
    };

    var bindDragListeners = function (e) {
        e.preventDefault();
        e.stopPropagation();
        this.getPrivateVars()._dragStartPosition = this.getClickOrTouchPositionRelativeToParent(e);

        document.body.addEventListener("mousemove", this.getPrivateVars()._moveScrollerOnDrag);
        document.body.addEventListener("mouseup", this.getPrivateVars()._unbindAndPerformScroll);
        // document.body.addEventListener("mouseout", this.getPrivateVars()._unbindAndPerformScroll);
    };

    var moveScrollerOnDrag = function (e) {
        e.preventDefault();
        e.stopPropagation();
        var currDragPosition = this.getClickOrTouchPositionRelativeToParent(e),
            availableScrollSize = this.getPrivateVars().availableScrollSize,
            totalScrollSize = this.getPrivateVars().totalScrollSize,
            draggerSize = 100 * availableScrollSize / totalScrollSize,
            distanceMovedSinceDragStart = currDragPosition - this.getPrivateVars()._dragStartPosition,
            distanceMovedPercentage = distanceMovedSinceDragStart / availableScrollSize * 100;

        var draggingPosition;
        switch (this.orientation) {
            case ScrollerClass.Orientations.VERTICAL:
                var scrollerTop = parseInt(this.getPrivateVars().scroller.style.top);
                draggingPosition = scrollerTop + distanceMovedPercentage;
                if (draggingPosition >= 0 && draggingPosition + draggerSize <= 100) {
                    this.getPrivateVars().scroller.style[Heuristix.support.transform] = "translate3d(0,{0}px,0)".format(distanceMovedSinceDragStart);

                    var scrolledDistance = parseInt((draggingPosition - currDragPosition) * availableScrollSize / 100);
                    this.performScrollOnElement(parseInt(draggingPosition * availableScrollSize / 100));
                }
                break;
            case ScrollerClass.Orientations.HORIZONTAL:
                var scrollerLeft = parseInt(this.getPrivateVars().scroller.style.left);
                draggingPosition = scrollerLeft + distanceMovedPercentage;
                if (draggingPosition >= 0 && draggingPosition + draggerSize <= 100) {
                    this.getPrivateVars().scroller.style[Heuristix.support.transform] = "translate3d({0}px,0,0)".format(distanceMovedSinceDragStart);
                }
                break;
        }
    };

    var unbindAndPerformScroll = function (e) {
        e.stopPropagation();
        var currDragPosition = this.getClickOrTouchPositionRelativeToParent(e),
            availableScrollSize = this.getPrivateVars().availableScrollSize,
            totalScrollSize = this.getPrivateVars().totalScrollSize,
            draggerSize = 100 * availableScrollSize / totalScrollSize,
            scrollerDims = this.getPrivateVars().scroller.getBoundingClientRect(),
            distanceMovedSinceDragStart = currDragPosition - this.getPrivateVars()._dragStartPosition,
            distanceMovedPercentage = distanceMovedSinceDragStart / availableScrollSize * 100;

        var scrollByPixels = distanceMovedSinceDragStart, scrollToPixels = 0, draggingPosition;

        this.getPrivateVars().scroller.style[Heuristix.support.transform] = "translate3d(0,0,0)"; // Reseting this transform that was set during drag
        switch (this.orientation) {
            case ScrollerClass.Orientations.VERTICAL:
                var scrollerTop = parseInt(this.getPrivateVars().scroller.style.top), newTop = 0;
                draggingPosition = scrollerTop + distanceMovedPercentage;
                if (draggingPosition >= 0 && draggingPosition + draggerSize <= 100) {
                    // scrollerDims.top is how far scroller is from the top (factoring in the transform)
                    newTop = this.normalizeDimension(scrollerDims.top) / availableScrollSize * 100;
                } else if (draggingPosition < 0) {
                    scrollByPixels = Math.floor(-scrollerTop * availableScrollSize / 100); // Convert scrollerTop from % to px
                } else {
                    newTop = 100 - draggerSize;
                    scrollByPixels = Math.ceil(newTop * availableScrollSize / 100) - this.getPrivateVars()._dragStartPosition;
                }
                newTop = Math.round(newTop);
                this.updateScrollerPosition(newTop);
                scrollToPixels = Math.ceil(newTop * availableScrollSize / 100);
                ;
                break;
            case ScrollerClass.Orientations.HORIZONTAL:
                var scrollerLeft = parseInt(this.getPrivateVars().scroller.style.left), newLeft = 0;
                draggingPosition = scrollerLeft + distanceMovedPercentage;
                if (draggingPosition >= 0 && draggingPosition + draggerSize <= 100) {
                    // scrollerDims.left is how far scroller is from the left (factoring in the transform)
                    newLeft = this.normalizeDimension(scrollerDims.left) / availableScrollSize * 100;
                } else if (draggingPosition < 0) {
                    scrollByPixels = Math.floor(-scrollerLeft * availableScrollSize / 100); // Convert scrollerLeft from % to px
                } else {
                    newLeft = 100 - draggerSize;
                    scrollByPixels = Math.ceil(newLeft * availableScrollSize / 100) - this.getPrivateVars()._dragStartPosition;
                }
                newLeft = Math.round(newLeft);
                this.updateScrollerPosition(newLeft);
                scrollToPixels = Math.ceil(newTop * availableScrollSize / 100);
                ;
                break;
        }

        this.getPrivateVars()._dragStartPosition = 0;
        document.body.removeEventListener("mousemove", this.getPrivateVars()._moveScrollerOnDrag);
        document.body.removeEventListener("mouseup", this.getPrivateVars()._unbindAndPerformScroll);
        document.body.removeEventListener("wheel", this.getPrivateVars()._moveScrollerOnMouseWheel);
        // document.body.removeEventListener("mouseout", this.getPrivateVars()._unbindAndPerformScroll);

        this.fire("scrollby", scrollByPixels);
        this.fire("scrollto", scrollToPixels);
    };

    var moveScrollOnMouseWheel = function (e) {
        var currPosition = this.getPrivateVars().currPosition,
            availableScrollSize = this.getPrivateVars().availableScrollSize,
            totalScrollSize = this.getPrivateVars().totalScrollSize;

        var draggerSize = 100 * availableScrollSize / totalScrollSize;
        var wheelDisplacement = -(e.wheelDelta / 120) * 3;

        if (typeof e.wheelDelta === "undefined") { // FireFox
            // e.deltaY value is in range of 100 from mouse and are in range of 10 from trackpad
            wheelDisplacement = e.deltaY;
        }
        var newPosition = wheelDisplacement + currPosition;
        if (wheelDisplacement < 0) {
            // scroll up
            newPosition = Math.max(0, newPosition);
        } else {
            // scroll down
            var maxPosition = 100 - draggerSize;
            newPosition = Math.min(maxPosition, newPosition);
        }
        var scrolledDistance = parseInt((newPosition - currPosition) * availableScrollSize / 100);
        this.updateScrollerPosition(newPosition);
        this.fire("scrollby", scrolledDistance);
        this.fire("scrollto", parseInt(newPosition * availableScrollSize / 100));
        e.preventDefault();
    };

    Utils.extend(ScrollerClass.prototype, {
        init: function () {
            var scrollContainer = document.createElement("div");
            scrollContainer.classList.add("scroller-ctr");
            if (this.ctrCls) {
                scrollContainer.classList.add(this.ctrCls);
            }
            var scroller = document.createElement("div");
            scroller.classList.add("scroller");

            switch (this.orientation) {
                case ScrollerClass.Orientations.VERTICAL:
                    scrollContainer.classList.add("vertical");
                    break;
                case ScrollerClass.Orientations.HORIZONTAL:
                    scrollContainer.classList.add("horizontal");
                    break;
            }

            scrollContainer.appendChild(scroller);
            this.renderTo.appendChild(scrollContainer);
            this.renderTo.classList.add("position-relative");
            if (this.renderTo.firstChild) {
                this.renderTo.firstChild.classList.add("no-browser-scroll");
            }
            this.bind("scrollto", this.performScrollOnElement, this);

            scrollContainer.addEventListener("click", this.getPrivateVars()._checkAndPerformScrollFn);
            scroller.addEventListener("mousedown", this.getPrivateVars()._bindDragListeners);
            this.renderTo.addEventListener("wheel", this.getPrivateVars()._moveScrollerOnMouseWheel);
            this.getPrivateVars().scrollContainer = scrollContainer;
            this.getPrivateVars().scroller = scroller;
        },

        render: function () {
            var elementHeight = this.getPrivateVars().availableScrollSize,
                totalScrollSize = this.getPrivateVars().totalScrollSize;

            if (totalScrollSize > elementHeight) { // Scrolling is needed
                var draggerSizePercentage = parseInt(100 * elementHeight / totalScrollSize);
                this.getPrivateVars().scroller.style.height = "{0}%".format(draggerSizePercentage);
                this.updateScrollerPosition();
                this.getPrivateVars().scrollContainer.classList.remove("hide");
            } else {
                if (!this.getPrivateVars().scrollContainer.classList.contains("hide")) {
                    this.getPrivateVars().scrollContainer.classList.add("hide");
                }
            }
        },

        destroy: function () {
            var scrollContainer = this.getPrivateVars().scrollContainer;
            this.getPrivateVars().scrollContainer.removeEventListener("click", this.getPrivateVars()._checkAndPerformScrollFn);
            this.getPrivateVars().scroller.removeEventListener("mousedown", this.getPrivateVars()._bindDragListeners);
            this.renderTo.removeEventListener("wheel", this.getPrivateVars()._moveScrollerOnMouseWheel);
            scrollContainer.parentNode.removeChild(scrollContainer);
            this.unbind("scrollto", this.performScrollOnElement, this);
        },

        performScrollOnElement: function (scrollTo) {
            // scrollTo is on the scale of 0-availableScrollSize. Convert this to the scale of 0-totalScrollsize
            var availableScrollSize = this.getPrivateVars().availableScrollSize,
                totalScrollSize = this.getPrivateVars().totalScrollSize;
            scrollTo = Math.ceil(scrollTo * totalScrollSize / availableScrollSize);
            switch (this.orientation) {
                case ScrollerClass.Orientations.VERTICAL:
                    this.renderTo.firstChild.scrollTop = scrollTo;
                    break;
                case ScrollerClass.Orientations.HORIZONTAL:
                    this.renderTo.firstChild.scrollLeft = scrollTo;
                    break;
            }
        },

        updateScrollerPositionByPixel: function (newPositionPixels) {
            var totalScrollerSize = this.getPrivateVars().totalScrollSize;
            this.updateScrollerPosition(100 * (newPositionPixels / totalScrollerSize));
        },

        updateScrollerPosition: function (newPosition) {
            if (typeof newPosition !== "undefined") {
                this.getPrivateVars().currPosition = newPosition || 0;
            }
            switch (this.orientation) {
                case ScrollerClass.Orientations.VERTICAL:
                    this.getPrivateVars().scroller.style.top = "{0}%".format(this.getPrivateVars().currPosition);
                    break;
                case ScrollerClass.Orientations.HORIZONTAL:
                    this.getPrivateVars().scroller.style.left = "{0}%".format(this.getPrivateVars().currPosition);
                    break;
            }
        },

        getClickOrTouchPositionRelativeToParent: function (e) {
            var parentDims = this.renderTo.getBoundingClientRect();
            return this.orientation === ScrollerClass.Orientations.VERTICAL ?
                e.clientY - parentDims.top : e.clientX - parentDims.left;
        },

        normalizeDimension: function (dimValue) {
            var parentDims = this.renderTo.getBoundingClientRect();
            return this.orientation === ScrollerClass.Orientations.VERTICAL ?
                dimValue - parentDims.top : dimValue - parentDims.left;
        }

    });


    //// ENUMs

    ScrollerClass.Orientations = {
        VERTICAL: 1,
        HORIZONTAL: 2
    };

    return ScrollerClass;
})();

module.exports = Skilltron.util.Scroller;
