Utils.namespace("Skilltron.model.document");

Skilltron.model.document.PageCollectionModel = (function () {

    var PageCollectionModelClass = function (pagesInfo) {
        this.pagesInfo = pagesInfo || [];

        var privateVars = { pages: [] };
        this.getPrivateVars = function () {
            return privateVars;
        };

        this.init();
    };

    Utils.extend(PageCollectionModelClass.prototype, {
        init: function () {
            var cumX = 0, cumY = 0, margin = 2 * 10, pageItem;

            this.pagesInfo.forEach(function (pageInfo) {
                pageItem = {
                    position: new Heuristix.Point(cumX, cumY),
                    size: new Heuristix.Size(pageInfo.pageSize)
                };
                pageItem.size.resizeBy(margin, margin); // Stretch the size of each page by 10px margin on the sides - per CSS
                this.getPrivateVars().pages.push(pageItem);
                cumY += pageItem.size.height;
            }, this);
        },

        setAlteredPageSize: function (pageNumber, newSize) {
            var pageToAlter = this.pagesInfo[pageNumber - 1];
            pageToAlter.pageSize = new Heuristix.Size(newSize);

            // Re-initialize
            this.getPrivateVars().pages.splice(0, this.getPrivateVars().pages.length);
            this.init();
        },

        getMostVisiblePageWithinArea: function (userViewPortion) {
            var visiblePages = [], visibleAreaSizes = [], mostVisiblePage = 1;
            this.getPrivateVars().pages.forEach(function (page, i) {
                if (Heuristix.MathTransforms.doRectanglesOverlap(userViewPortion.position, userViewPortion.size, page.position, page.size)) {
                    var visibleAreaSize =
                        Math.min(page.position.y + page.size.height, userViewPortion.position.y + userViewPortion.size.height) -
                        Math.max(userViewPortion.position.y, page.position.y);
                    visiblePages.push(i + 1);
                    visibleAreaSizes.push(visibleAreaSize);
                }
            });

            // Find which visible page covers more area on screen
            if(visibleAreaSizes.length !== 0) {
                var maxSize = Math.maxOfArray(visibleAreaSizes);
                var indexInArray = visibleAreaSizes.indexOf(maxSize);
                mostVisiblePage = visiblePages[indexInArray];
            }
            else
            {
                mostVisiblePage = this.getPrivateVars().pages.length;
            }

            return mostVisiblePage;
        }
    });

    return PageCollectionModelClass;

})();

module.exports = Skilltron.model.document.PageCollectionModel;
