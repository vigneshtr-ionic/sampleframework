/**
 * Created by ragu on 14-02-2017.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.OptimizedListingMixin = {

    getInitialState: function () {
        return {
            sidePadding: 0,
            itemsPerRow: 0,
            itemsPerColumn: 0
        };
    },

    componentDidMount: function () {
        this.checkMethods();

        var ctrRef = this.getContainerRef();
        if (ctrRef) {
            var dims = ctrRef.getBoundingClientRect();
            var listParams = this.getEssentialListDims();
            var minSidePadding = 36;

            var itemsPerRow = Math.floor((dims.width - minSidePadding) / listParams.listItemWidth);
            var remWidth = dims.width - (itemsPerRow * listParams.listItemWidth);
            var sidePadding = Math.floor(remWidth / 2);
            var itemsPerColumn = Math.ceil((dims.height - listParams.listTop) / listParams.listItemHeight);

            console.log("sidePadding={0},itemsPerRow={1},itemsPerColumn={2}".format(sidePadding, itemsPerRow, itemsPerColumn));
            this.setState({
                sidePadding: sidePadding,
                itemsPerRow: itemsPerRow,
                itemsPerColumn: itemsPerColumn,
                limit: itemsPerRow * itemsPerColumn
            }, function () {
                this.onListingContainerReady(); // calling in callback as limit on state is important for API call
            });
        } else {
            this.onListingContainerReady();
        }

    },

    checkMethods: function () {
        if (!Utils.isFunction(this.getContainerRef)) {
            throw "Consumer should implement getContainerRef()";
        } else if (!Utils.isFunction(this.getEssentialListDims)) {
            throw "Consumer should implement getEssentialListDims()";
        }
        return true;
    }

};