Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.module");

SkilltronUI.view.module.ActivityListing = React.createClass({
    mixins: [SortableMixin, SkilltronUI.mixin.UIStateMixin],

    propTypes: {
        ctrCls: React.PropTypes.string,
        activities: React.PropTypes.array.isRequired, // its used to modify from sortable end
        allowReordering: React.PropTypes.bool
    },

    sortableOptions: {
        handle: ".move-icon",
        disabled: false,
        model: "activities",
        ghostClass: 'reorder-ghost', // TODO: Not correctly done as of now
        ref: "activitylisting",
        forceFallback: Heuristix.BrowserDetect.isFirefox()
    },

    componentDidMount: function () {
        if (this.props.allowReordering) {
            this._sortableInstance.option("disabled", false);
        } else {
            this._sortableInstance.option("disabled", true);
        }
    },

    // Sortable onEnd handler
    handleEnd: function (e) {
        var initialPosition = e.oldIndex + 1,
            newPosition = e.newIndex + 1;

        console.log("Scroll ended: " + initialPosition + " to " + newPosition);
        if (initialPosition === newPosition) {
            return;
        } else if (initialPosition < newPosition) {
            this.props.onQuestionMoveDown(initialPosition, newPosition);
        } else {
            this.props.onQuestionMoveUp(initialPosition, newPosition);
        }
    },

    getScrollState: function () {
        var listElement = this.refs.activitylisting;
        if (typeof listElement != 'undefined') {
            Skilltron.app.AppHelper.persistUIState(this.props.uiStateId, {
                x: listElement.scrollLeft,
                y: listElement.scrollTop
            });
        }
    },

    setScrollState: function (scrollState) {
        var listElement = this.refs.activitylisting;
        if (typeof listElement !== 'undefined') {
            listElement.scrollTop = scrollState.y;
        }
    },

    navigateToCreation: function () {
        if (!this.props.contextId) {
            Skilltron.app.AppHelper.navigateToUrl("/programs/{0}/buzz/creation".format(this.props.programId));
        } else {
            Skilltron.app.AppHelper.navigateToUrl("/skillarea/{0}/{1}/buzz/creation"
                .format(this.props.programId, this.props.contextId));
        }
    },

    render: function () {
        return (
            <ul className={this.props.ctrCls} ref="activitylisting">
                {this.props.children}
            </ul>);
    }
});