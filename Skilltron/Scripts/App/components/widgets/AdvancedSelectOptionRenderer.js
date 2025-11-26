Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.AdvancedSelectOptionRenderer = React.createClass({
    propTypes: {
        children: React.PropTypes.node,
        className: React.PropTypes.string,
        isDisabled: React.PropTypes.bool,
        isSelected: React.PropTypes.bool,
        onSelect: React.PropTypes.func,
        option: React.PropTypes.object.isRequired,
    },

    triggerSelection: function (event) {
        event.preventDefault();
        event.stopPropagation();
        this.props.onSelect(this.props.option, event);
    },

    render: function () {
        var image = "";
        if (this.props.option.imageUrl) {
            if (Skilltron.app.SimpleFileHelper.isHttpUrl(this.props.option.imageUrl)) {
                image = <img src={this.props.option.imageUrl}/>
            } else {
                image = <AppIcon ctrCls="AdvancedSelectOptionRenderer-options-svg" iconCls={this.props.option.imageUrl}/>
            }
        }

        return (
            <div className={this.props.className} onClick={this.triggerSelection}
                 title={this.props.option.label} className="AdvancedSelectOptionRenderer-options">
                <span className="AdvancedSelectOptionRenderer-option">
                    {image}
                    <span className="AdvancedSelectOptionRenderer-option-name">{this.props.children}</span>
                </span>
            </div>
        );
    }
});
