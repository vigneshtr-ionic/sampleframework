Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.NumericFilter = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        value: React.PropTypes.number,
        conditionalOperator: React.PropTypes.string,
        onFilterChange: React.PropTypes.func
    },

    getDefaultProps: function(){
        return {
            ctrCls: '',
            value: null,
            onFilterChange: Utils.emptyFn,
            operator: null
        }
    },

    render: function() {
        var ConditionalOperators = [{
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.eq"),
            value: 'eq'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.gt"),
            value: 'gt'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.ge"),
            value: 'ge'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.lt"),
            value: 'lt'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.le"),
            value: 'le'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.ne"),
            value: 'ne'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.empty"),
            value: 'empty'
        }, {
            label: S.getLocaleText("widgets.numericFilter.conditionalOperators.notempty"),
            value: 'notempty'
        }];

        return (
            <div className={"numeric-filter-wrapper {0}".format(this.props.ctrCls)}>
                <SelectControl 
                    className={"conditional-operator"}
                    searchable={true}
                    disabled={false}
                    multi={false}
                    closeMenuOnSelect={true}
                    value={this.props.conditionalOperator}
                    options={ConditionalOperators}
                    clearable={true}
                    onChange={this.handleOperatorChange}/>

                <SkilltronUI.util.ActionInput 
                    key={this.props.value}
                    ctrCls={"numeric-filter-input"}
                    allowDecimal={true}
                    readonly={this.isEmptyFilter(this.props.conditionalOperator)}
                    value={this.props.value === null ? '' : this.props.value}
                    onBlur={this.handleValueChange}/>
            </div>
        );
    },

    isEmptyFilter: function(operator){
        return ["empty", "notempty"].indexOf(operator) > -1;
    },

    handleOperatorChange: function(selectedOption) {
        this.props.onChange((selectedOption || {}).value, this.props.value);
    },

    handleValueChange: function(value) {
        this.props.onChange(this.props.conditionalOperator, value);
    }
});