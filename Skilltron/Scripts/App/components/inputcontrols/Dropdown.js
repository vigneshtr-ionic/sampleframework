Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util")

SkilltronUI.util.Dropdown = React.createClass({
    propTypes: {
        items: React.PropTypes.array.isRequired,
        defaultItemIndex: React.PropTypes.number,
        data: React.PropTypes.any,
        ctrCls: React.PropTypes.string,
        valueProperty: React.PropTypes.string,
        valueRenderFunction: React.PropTypes.func,
        onSelect: React.PropTypes.func,
        displayTriggerRenderer: React.PropTypes.func,
        placeholder: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            defaultItemIndex: 0,
            ctrCls: "",
            onSelect: Utils.emptyFn,
            displayTriggerRenderer: null,
            placeholder: ""
        }
    },

    getInitialState: function () {
        return {
            selectedItemIndex: this.props.defaultItemIndex,
            dropdownShown: false
        };
    },

    render: function () {
        var dropdownItems = [], dropdownLabel = S.getLocaleText("common.noItemsLabel");
        var renderer = "";
       
        this.props.items.forEach(function (dropdownItem, i) {
            var dropDown = (typeof dropdownItem == 'object') ? dropdownItem : {};
            /*if (this.props.valueProperty) {
             display = dropdownItem[this.props.valueProperty];
             } else if (typeof this.props.valueRenderFunction === "function") {
             display = this.props.valueRenderFunction(dropdownItem);
             } else if (typeof dropdownItem === "string" || typeof dropdownItem === "number") {
             display = dropdownItem;
             }
             if (i === this.state.selectedItemIndex) {
             dropdownLabel = display;
             }
             dropdownItems.push(
             <li key={i + 1} onClick={this.selectDropdownItem} data-index={i}>
             {display}
             </li>);
             if(typeof dropdownItem.value!='undefined') {
             dropDown.value = dropdownItem.value;
             }
             else
             {*/

            if (typeof dropDown !== 'undefined') {
                if (typeof this.props.valueRenderFunction === "function") {
                    renderer = this.props.valueRenderFunction;
                }

                if (this.props.valueProperty) {
                    dropDown.display = dropDown[this.props.valueProperty];
                }

                if (typeof dropDown.value === 'undefined') {
                    dropDown.value = i;
                }

                if (typeof dropDown.display != "undefined") {
                    dropDown.label = dropDown.display;
                }
                else {
                    dropDown.label = dropdownItem;
                }

                if (i === this.state.selectedItemIndex) {
                    dropdownLabel = dropDown.value;
                }

                if (typeof dropDown == "object") {
                    dropdownItems.push(dropDown);
                }
            }
        }, this);

        /*var dropdownTriggerElement;
         if (typeof dropdownLabel === "object") {
         dropdownTriggerElement =
         <AppButton buttonLabel=" " clickHandler={this.showHideDropdown}>
         {dropdownLabel}
         <AppIcon ctrCls="dropdown-arrow" iconCls="icon-dropdown"/>
         </AppButton>;
         } else {
         dropdownTriggerElement =
         <AppButton buttonLabel={dropdownLabel} clickHandler={this.showHideDropdown}>
         <AppIcon ctrCls="dropdown-arrow" iconCls="icon-dropdown"/>
         </AppButton>;
         }*/

        return (
            <div className={"dropdown " + this.props.ctrCls}>
                {renderer != "" ?
                    <SelectControl name="form-field-name"
                                   value={dropdownLabel}
                                   optionRenderer={renderer}
                                   valueRenderer={this.props.displayTriggerRenderer || renderer}
                                   searchable={false}
                                   clearable={false}
                                   options={dropdownItems}
                                   placeholder={this.props.placeholder || S.getLocaleText("common.selectLabel") }
                                   onChange={this.selectDropdownItem}/> :
                    <SelectControl name="form-field-name"
                                   value={dropdownLabel}
                                   valueRenderer={this.props.displayTriggerRenderer}
                                   searchable={false}
                                   clearable={false}
                                   placeholder={this.props.placeholder || S.getLocaleText("common.selectLabel") }
                                   options={dropdownItems}
                                   onChange={this.selectDropdownItem}/>
                }
                {/*{dropdownTriggerElement}
                 <ul className={"dropdown-items " + (this.state.dropdownShown ? "show" : "hide")}>
                 {dropdownItems}
                 </ul>*/}
            </div>);
    },

    showHideDropdown: function (e) {
        e.stopPropagation();
        this.setState({
            dropdownShown: !this.state.dropdownShown
        });
    },

    selectDropdownItem: function (e) {
        if (e == null)
            return;
        var me = this;
        this.setState({
            selectedItemIndex: e.value,
            dropdownShown: false
        }, function () {
            me.props.onSelect(e, me.props.data, e.value);
        });
        /*e.stopPropagation();
         var index = parseInt(e.currentTarget.getAttribute("data-index")),
         itemData = this.props.items[index];

         var me = this;
         this.setState({
         selectedItemIndex: index,
         dropdownShown: false
         }, function () {
         me.props.onSelect(itemData, me.props.data, index);
         });
         */


    }
});
