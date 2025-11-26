Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.Checkbox = React.createClass({
    propTypes: {
        checked: React.PropTypes.bool.isRequired,
        data: React.PropTypes.any,
        stateControlled: React.PropTypes.bool,
        cls: React.PropTypes.string,
        readonly: React.PropTypes.bool,
        disabled: React.PropTypes.bool,
        onCheckboxChange: React.PropTypes.func,
        checkBoxLabel: React.PropTypes.string,
        isProcessing: React.PropTypes.bool,
        uniqueId: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            onCheckboxChange: Utils.emptyFn,
            cls: "",
            readonly: false,
            disabled: false,
            checkBoxLabel: "",
            isProcessing: false,
            uniqueId: "",
        };
    },

    getInitialState: function () {
        return {
            checked: this.props.checked
        };
    },

    componentWillReceiveProps:function(nextProps) {
        if(nextProps.checked!==this.props.checked){
            this.setState({
                checked:nextProps.checked
            });
        }
    },


    toggleCheckbox: function (data,e) {
        // var onCheckboxChange = this.props.onCheckboxChange || Utils.emptyFn;
        if (this.props.stateControlled) {
            this.setState({
                checked: !this.state.checked
            });
            this.props.onCheckboxChange(this.state.checked, e, data);
        } else {
            var checkboxEl = ReactDOM.findDOMNode(this.refs.checkbox);
            this.props.onCheckboxChange(checkboxEl.classList.contains("active"), e, data);
        }
    },

    render: function () {
        var currentCheckedState = this.props.stateControlled ? this.state.checked : this.props.checked;
        var activeCls = currentCheckedState ? "active" : "";
        var isDisabled = (this.props.disabled || this.props.readonly)
        var readOnlyCls = isDisabled ? "checkbox-readonly" : "";
        var checkBoxBtn = this.props.isProcessing
            ? <div className="animated-spinner-2"/>
            : <div
                ref="checkbox"
                className={"checkbox-btn {0} {1}".format(activeCls, readOnlyCls)}
            >
                <div className={"checkbox-highlight"}/>
            </div>;
        return <div
            className={"checkbox-row {0}".format(this.props.cls)}
            onClick={!isDisabled ? this.toggleCheckbox.bind(this, this.props.data) : Utils.emptyFn}
            data-dz-unique-id={`checkbox-row-${this.props.uniqueId}`}
        >
            {checkBoxBtn}
            {this.props.checkBoxLabel && <div className={"setting-text"}>
                {this.props.checkBoxLabel}
            </div>}
        </div>;
    }
});