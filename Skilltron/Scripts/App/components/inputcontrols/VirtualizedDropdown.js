Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.VirtualizedDropdown = React.createClass({
    propTypes: {
        maxHeight: React.PropTypes.number,
        optionRenderer: React.PropTypes.func,
        className: React.PropTypes.string,
        clearable: React.PropTypes.bool,
        searchable: React.PropTypes.bool,
        value: React.PropTypes.oneOfType([React.PropTypes.number, React.PropTypes.array]),
        valueRenderer: React.PropTypes.func,
        disabled: React.PropTypes.bool,
        multi: React.PropTypes.bool,
        placeholder: React.PropTypes.string,
        onChange: React.PropTypes.func,
        options: React.PropTypes.array,
        menuContainerStyle: React.PropTypes.object,
        menuPosition: React.PropTypes.string,
        isLoading: React.PropTypes.bool,
        onFocus: React.PropTypes.func,
        loadingMessage: React.PropTypes.string,
        isUsingNewApi :React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            maxHeight: 200,
            disabled: false,
            multi: false,
            closeMenuOnSelect: false,
            searchable: false,
            placeholder: "",
            menuContainerStyle: {},
            menuPosition: 'bottom',
            isLoading: false,
            onFocus: function() {},
            loadingMessage:'Loading...',
            isUsingNewApi: false
        }
    },

    getInitialState: function(){
        return{
            measurableCacheObject:  this.getCellMeasurableCache(),
            isFocused: false
        }
    },

    handleFocus: function() {
        if(!this.props.isUsingNewApi) return;
        if (!this.state.isFocused) {
            this.setState({ isFocused: true });
            this.props.onFocus();
        }
    },

    updateCellMeasurbleCache: function(){
        this.setState({
            measurableCacheObject: this.getCellMeasurableCache()
        })
    },

    getCellMeasurableCache: function(){
        return new Virtualized.CellMeasurerCache({
            defaultHeight: 35,
            fixedWidth: true
        });
    },

    render: function () {
        const {className,clearable,searchable,value,optionRenderer,valueRenderer,disabled,multi,placeholder,onChange,options,menuPosition, isLoading,loadingMessage} = this.props;

        const displayOptions = isLoading
            ? [{ value: 'loading', label: loadingMessage, disabled: true }]
            : options;

        return (
            <SelectControl
                className={className}
                clearable={clearable}
                searchable={searchable}
                value={value}
                optionRenderer={optionRenderer}
                onInputChange={this.updateCellMeasurbleCache}
                valueRenderer={valueRenderer}
                disabled={disabled}
                multi={multi}
                closeMenuOnSelect={!multi}
                placeholder={placeholder}
                onFocus={this.handleFocus}
                isLoading={isLoading}
                onMenuOpen={this.handleFocus}
                onChange={onChange}
                options={displayOptions}
                menuRenderer={this.renderMenu}
                backspaceToRemoveMessage={""}
                ignoreAccents={false}
                menuContainerStyle={{
                    top: menuPosition === 'top' ? 'auto' : '100%',
                    bottom: menuPosition === 'top' ? '100%' : 'auto',
                    position: 'absolute',
                    width: '100%'
                }}
                menuStyle={{overflow: 'hidden'}}
            />
        )
    },

    renderMenu: function (menuProps) {
        var me = this;
        var options = menuProps.options;
        var focusedOptionIndex = options.indexOf(menuProps.focusedOption)
        var innerRowRenderer = this.props.optionRenderer || this.optionRenderer
        var listHeight = this.calculateListHeight(options)

        function wrappedRowRenderer(rowProps) {
            return innerRowRenderer(Object.assign(menuProps, rowProps));
        }

        function rowHeight(index) {
            return me.calculateRowHeight(index)
        }

        return (
            <Virtualized.AutoSizer disableHeight={true}>
                {function (autoSizerProps) {
                    return <Virtualized.List
                        deferredMeasurementCache={me.state.measurableCacheObject}
                        height={listHeight}
                        rowCount={options.length}
                        rowHeight={rowHeight}
                        rowRenderer={wrappedRowRenderer}
                        scrollToIndex={focusedOptionIndex}
                        width={autoSizerProps.width}
                    />
                }}
            </Virtualized.AutoSizer>
        )
    },

    calculateListHeight: function (options) {
        var maxHeight = this.props.maxHeight
        var rowPadding = this.props.searchable ? 0 : 1
        var height = 0
        var cacheObject = this.state.measurableCacheObject
        for (var optionIndex = 0; optionIndex < options.length; optionIndex++) {
            height += cacheObject.rowHeight(optionIndex) + rowPadding
            if (height > maxHeight) {
                return maxHeight
            }
        }
        return height
    },

    calculateRowHeight: function (index) {
        var cacheObject = this.state.measurableCacheObject
        var rowHeight = cacheObject.rowHeight(index);
        if (rowHeight < cacheObject.defaultHeight) {
            return cacheObject.defaultHeight;
        }
        return rowHeight;
    },

    optionRenderer: function (optionProps) {
        var option = optionProps.options[optionProps.index];

        var className = ['Select-option']

        if (option === optionProps.focusedOption) {
            className.push('is-focused')
        }

        if (option.disabled) {
            className.push('is-disabled')
        }

        if (optionProps.valueArray && optionProps.valueArray.indexOf(option) >= 0) {
            className.push('is-selected')
        }

        if (option.className) {
            className.push(option.className)
        }

        return (
            <Virtualized.CellMeasurer
                cache={this.state.measurableCacheObject}
                columnIndex={0}
                key={optionProps.key}
                parent={optionProps.parent}
                rowIndex={optionProps.index}
            >
                <div
                    className={className.join(' ')}
                    style={optionProps.style}
                    title={option.title}
                    onClick={function () {
                        if (!option.disabled) {
                            return optionProps.onSelect(option);
                        }
                    }}
                    onMouseEnter={function () {
                        if (!option.disabled) {
                            return optionProps.focusOption(option);
                        }
                    }}
                >
                    {option[optionProps.labelKey]}
                </div>
            </Virtualized.CellMeasurer>
        )
    }
});
