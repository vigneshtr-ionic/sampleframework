Skilltron.app.AppHelper.reactNamespace("SkilltronUI.util");

SkilltronUI.util.CategorizedUserListingWidget = React.createClass({
    propTypes: {
        userList: React.PropTypes.array,
        categories: React.PropTypes.array.isRequired,
        skillRoleCountDetails: React.PropTypes.array,
        categoryName: React.PropTypes.string.isRequired,
        canAdd: React.PropTypes.bool,
        onAddClicked: React.PropTypes.func,
        userDeleteHandler: React.PropTypes.func,
        userSelectHandler: React.PropTypes.func,
        onCategoryExpand: React.PropTypes.func,
        canDeleteUser: React.PropTypes.bool,
        canSelectUser: React.PropTypes.bool,
        currentDeletingItem: React.PropTypes.object,
        userContext: React.PropTypes.number,
        user: React.PropTypes.object,
        isTabsExpanded: React.PropTypes.bool,
        ctrlCls: React.PropTypes.string
    },

    getDefaultProps: function () {
        return {
            userList: null,
            canAdd: false,
            canSelectUser: false,
            canDeleteUser: false,
            userDeleteHandler: Utils.emptyFn,
            userSelectHandler: Utils.emptyFn,
            isTabsExpanded: false,
            ctrlCls: "",
            totalUserCount:0
        }
    },

    getInitialState: function () {
        var expandedCategories = []
        if (this.props.isTabsExpanded) {
            expandedCategories = this.props.categories;
        }
        return {
            expandedCategories: Object.assign([], expandedCategories), // creating new copy of this.props.categories
            showSpinnerForCategory: false,
            usersWithUdfFields: {}
        };
    },

    getCategoryCount : function(userListPresent , usersUnderCategory){
      return userListPresent ? usersUnderCategory.length : (usersUnderCategory.roleName ? usersUnderCategory.userCount : 0);
    },

    render: function () {
        var itemsToRender = [];
        var userListPresent = this.props.userList !== null;
        this.props.categories.forEach(function (category) {
            var isExpanded = this.state.expandedCategories.contains(category);
            if(userListPresent){
              var usersUnderCategory = this.props.userList.filter(function (user) {
                  return user[this.props.categoryName] === category;
              }, this);
              var expandHandleCls = isExpanded ? "expanded" : "",
              extraCls = usersUnderCategory.length === 0 ? "not-clickable" : "",
              handlerFn = usersUnderCategory.length === 0 ? Utils.emptyFn : this.toggleCategoryDisplay;
            }else{
              var usersUnderCategory = this.props.skillRoleCountDetails.find(function (role) {
                  return role.roleName === category;
              }, this);
              usersUnderCategory = usersUnderCategory ? usersUnderCategory : {'roleName': '', 'userCount': 0};
              if(this.state.usersWithUdfFields[usersUnderCategory.roleName]){
                usersUnderCategory.userCount = this.state.usersWithUdfFields[usersUnderCategory.roleName].length;
              }
              var extraCls = usersUnderCategory.userCount === 0 ? "not-clickable" : "",
              expandHandleCls = isExpanded && this.state.usersWithUdfFields[category] ? "expanded" : "",
              handlerFn = usersUnderCategory.userCount !== 0 ? this.fetchUserUnderRole.bind(null, usersUnderCategory.roleName) : Utils.emptyFn;
            }

            if (!this.props.canAdd && usersUnderCategory.length === 0) {
                return;
            }

            var addToCategoryButton = "";
            if (this.props.canAdd) {
                addToCategoryButton = <AppButton buttonIconCls="icon-add2" buttonData={category}
                                                 buttonCls="category-add-user pull-right hidden-xs hidden-sm"
                                                 clickHandler={this.triggerAddHandler}/>;
            }

            itemsToRender.push(
                <div className={"category-item " + extraCls} key={category} onClick={handlerFn}
                     data-category={category}>
                    <AppIcon ctrCls={"item-handle " + expandHandleCls} iconCls="icon-next"/>
                    <div className="item-text">{"{0} ({1})".format(category, this.props.totalUserCount ? this.props.totalUserCount : this.getCategoryCount(userListPresent, usersUnderCategory))}</div>
                    {!this.state.usersWithUdfFields[category] && isExpanded && !userListPresent ? <div className="loading-spinner"/> : null}
                    {addToCategoryButton}
                </div>);
            if ((isExpanded && usersUnderCategory.length > 0) || (isExpanded && this.state.usersWithUdfFields[category])) {
                itemsToRender.push(
                    <SkilltronUI.util.UserListingWidget key={"{0}-list".format(category)} userList={userListPresent ? usersUnderCategory: this.state.usersWithUdfFields[category]}
                                                        userDeleteHandler={this.props.userDeleteHandler.bind(this, this.onUserDelete)}
                                                        userSelectHandler={this.props.userSelectHandler}
                                                        canDeleteUser={this.props.canDeleteUser}
                                                        currentDeletingItem={this.props.currentDeletingItem}
                                                        canSelectUser={this.props.canSelectUser}
                                                        user={this.props.user}/>
                );
            }
        }, this);

        return (
            <div className={"categorized-user-listing " + this.props.ctrlCls}>
                {itemsToRender}
            </div>);
    },

    fetchUserUnderRole: function (roleName) {
      if(!this.state.expandedCategories.contains(roleName)){
        var me = this;
        this.setState({
          expandedCategories: this.state.expandedCategories.concat([roleName])
        });
        var onCategoryExpand = function(userList){
          var usersWithUdfFields = me.state.usersWithUdfFields;
          usersWithUdfFields[roleName] = userList;
          me.setState({
              usersWithUdfFields: usersWithUdfFields
          });
        }
        if(!this.state.usersWithUdfFields[roleName]){
          this.props.onCategoryExpand(roleName, onCategoryExpand)
        }
      }else{
        var expandedCategories = this.state.expandedCategories;
        expandedCategories.forEach(function(category, index){
            if(category === roleName){
              expandedCategories.splice(index,1);
            }
        });
        this.setState({
          expandedCategories: expandedCategories
        });
      }
    },

    onUserDelete: function(user){
      var usersWithFields = this.state.usersWithUdfFields;
      usersWithFields[user.roleName].forEach(function (cUser , index) {
          if(cUser.userId === user.userId){
            usersWithFields[user.roleName].splice(index , 1)
          };
      });
      this.setState({
          usersWithUdfFields : usersWithFields
      });
    },

    triggerAddHandler: function (e, roleItem) {
        e.stopPropagation();
        if (this.props.onAddClicked) {
            this.props.onAddClicked(roleItem);
        }
    },

    toggleCategoryDisplay: function (e) {
        var chosenCategory = e.currentTarget.getAttribute("data-category"),
            allCategories = this.state.expandedCategories;

        if (allCategories.contains(chosenCategory)) {
            allCategories.remove(chosenCategory);
        } else {
            allCategories.push(chosenCategory);
        }

        this.setState({
            expandedCategories: allCategories
        });
    }
});
