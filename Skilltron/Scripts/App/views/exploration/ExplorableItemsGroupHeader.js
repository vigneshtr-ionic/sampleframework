Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.exploration");

SkilltronUI.view.exploration.ExplorableItemsGroupHeader = React.createClass({
    propTypes: {
        headingText: React.PropTypes.string.isRequired,
        ctrCls: React.PropTypes.string,
        groupName: React.PropTypes.string,
        groupItemIconCls: React.PropTypes.string,
        groupItemCount: React.PropTypes.number,
        groupItemName: React.PropTypes.string,
        onSelect: React.PropTypes.func
    },

    getDefaultProps: function () {
        return {
            groupName: "",
            groupItemIconCls: "icon-modules",
            ctrCls: "",
            groupItemCount: 0,
            onSelect: Utils.emptyFn
        };
    },

    render: function () {
        return (
            <div className={"explorable-group-heading " + this.props.ctrCls}>
                <div className="group-heading-text"><span className="show-loading-placeholder">{this.props.headingText}</span></div>
                {this.props.groupName ? <div className="group-name">"{this.props.groupName}"</div> : "" }
                {this.props.groupItemCount === 0 ? "" :
                    <SkilltronUI.util.ScalarDisplay caption={this.props.groupItemName}
                                                    ctrCls="group-item-count-display"
                                                    clsName={this.props.groupItemIconCls}
                                                    isLinear={true}
                                                    displayValue={this.props.groupItemCount}/>
                }
            </div>);
    }

});
