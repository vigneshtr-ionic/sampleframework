Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.ExpandingSearchBox = React.createClass({
    propTypes: {
        ctrCls: React.PropTypes.string,
        value: React.PropTypes.string,
        isLoading: React.PropTypes.bool,
        onChange: React.PropTypes.func,
        placeholder: React.PropTypes.string,
        isExpanded: React.PropTypes.bool, //This prop is for two way binding, which means both the parent and child will influence the expansion of search bar
        onSearchSubmit: React.PropTypes.func,
        onKeyDown: React.PropTypes.func,
        noCollapse: React.PropTypes.bool,
        isClearable: React.PropTypes.bool,
        onClear: React.PropTypes.func
    },
    getDefaultProps: function () {
        return {
            ctrCls: "",
            value: "",
            isLoading: false,
            onChange: Utils.emptyFn,
            placeholder: "",
            isExpanded: false,
            onSearchSubmit: Utils.emptyFn,
            onKeyDown: Utils.emptyFn,
            onClear: Utils.emptyFn,
            noCollapse: false,
            isClearable: false
        }
    },
    getInitialState: function () {
        return {
            isExpanded: this.props.noCollapse
        }
    },

    componentWillReceiveProps: function (nextProps) {
        if (this.state.isExpanded !== nextProps.isExpanded) {
            this.setState({
                isExpanded: nextProps.isExpanded
            });
        }

    },

    render: function () {
        var loadingIcon = (
            <div className={"loading-container {0}".format(this.state.isExpanded ? 'loading-search-expand' : '')}>
                <div className="loading-spinner enabled-status"/>
            </div>
        );
        var iconElement = this.props.isLoading ? loadingIcon : this.renderSearchButton();
        var onBlur = this.props.noCollapse ? Utils.emptyFn : this.disableSearch;
        var noCollapseCls = this.props.noCollapse ? " no-collapse" : "";
        var ctrCls = this.props.ctrCls + noCollapseCls;
        var toRender = (
            <div
                className={"combined-input icon-correct expanding-search-bar corp-trainer-search-form {0}".format(ctrCls)}
                ref={"searchform"}>
                <input type="text"
                       onKeyDown={this.props.onKeyDown}
                       className={"combined-input-box {0}".format(this.state.isExpanded ? 'search-enable' : '')}
                       ref="_searchInput" value={this.props.value}
                       placeholder={this.props.placeholder}
                       onChange={this.props.onChange}
                       onFocus={this.displaySearchBox}
                       onBlur={onBlur}/>
                {this.renderClearButton()}
                {iconElement}
            </div>
        );
        return toRender;
    },

    renderClearButton: function () {
        var clearBtn = "";
        if (this.props.value.trim() !== "" && this.state.isExpanded && !this.props.isLoading && this.props.isClearable) {
            clearBtn =
                <AppButton
                    buttonCls={"clear-btn user-search-clear "}
                    buttonIconCls={"corp-close-icon"}
                    isNewIcon={true}
                    clickHandler={this.props.onClear}/>
        }
        return clearBtn;
    },

    renderSearchButton: function () {
        var searchTrigger = this.state.isExpanded ? "" : (
            <div className={"search-enable-trigger"} onClick={this.displaySearchBox}></div>);
        var searchButton = (<div className={"search-button"} onClick={this.props.onSearchSubmit}>
            {searchTrigger}
            <AppButton buttonCls={"search-icon {0}".format(!this.state.isExpanded ? 'search-icon-alone' : '')}
                       buttonIconCls={"icon-search"} clickHandler={this.props.onSearchSubmit}/>
        </div>);
        return searchButton;
    },
    setFocus: function () {
        var me = this;
        if (this.state.isExpanded) {
            setTimeout(function () {
                if (me.refs._searchInput) {
                    me.refs._searchInput.focus();
                }
            }, 50);
        }
    },

    displaySearchBox: function () {
        this.setState({
            isExpanded: true
        }, this.setFocus)
    },


    disableSearch: function () {
        var me = this;
        setTimeout(function () {
            me.setState({
                isExpanded: false
            })
        }, 150)

    }
});