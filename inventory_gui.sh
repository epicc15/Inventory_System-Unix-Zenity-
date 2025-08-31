#!/bin/bash

FILE="inventory.csv"
PASSWORD_FILE="password.txt"
CART_FILE="cart.csv"

# Initialize files if not exist
if [ ! -f "$FILE" ]; then
    echo "ItemID,ItemName,Category,Quantity,Price,LastUpdated" > "$FILE"
fi

if [ ! -f "$PASSWORD_FILE" ]; then
    echo "admin:1234" > "$PASSWORD_FILE"
fi

if [ ! -f "$CART_FILE" ]; then
    echo "ItemID,Quantity" > "$CART_FILE"
fi

# Admin functionalities
admin_interface() {
    while true; do
        choice=$(zenity --list --title="Admin Panel" \
                       --column="Option" --height=300 --width=400 \
                       "Manage Inventory" "Reset Password" "Logout")

        case $choice in
            "Manage Inventory")
                manage_inventory
                ;;
            "Reset Password")
                current_password=$(zenity --password --title="Reset Password" --text="Enter current password:")
                saved_password=$(grep "^admin:" "$PASSWORD_FILE" | cut -d":" -f2)

                if [ "$current_password" == "$saved_password" ]; then
                    new_password=$(zenity --password --title="Reset Password" --text="Enter new password:")
                    echo "admin:$new_password" > "$PASSWORD_FILE"
                    zenity --info --text="Password reset successfully."
                else
                    zenity --error --text="Incorrect current password."
                fi
                ;;
            "Logout")
                break
                ;;
            *)
                zenity --error --text="Invalid choice."
                ;;
        esac
    done
}

# User functionalities
user_interface() {
    while true; do
        choice=$(zenity --list --title="User Panel" \
                       --column="Option" --height=300 --width=400 \
                       "View Inventory" "Add to Cart" "Generate Bill" "Logout")

        case $choice in
            "View Inventory")
                inventory=$(column -s "," -t "$FILE")
                zenity --text-info --title="Inventory List" --width=600 --height=400 --filename=<(echo "$inventory")
                ;;
            "Add to Cart")
                item_id=$(zenity --entry --title="Add to Cart" --text="Enter Item ID:")
                quantity=$(zenity --entry --title="Add to Cart" --text="Enter Quantity:")

                if grep -q "^$item_id," "$FILE"; then
                    available_quantity=$(grep "^$item_id," "$FILE" | cut -d"," -f4)

                    if [ "$quantity" -le "$available_quantity" ]; then
                        last_updated=$(date +%Y-%m-%d)
                        awk -F"," -v id=$item_id -v qty=$quantity -v date=$last_updated \
                            'BEGIN {OFS=","} {if ($1 == id) $4-=$quantity; if ($1 == id) $6=date; print $0}' "$FILE" > temp && mv temp "$FILE"

                        item_name=$(grep "^$item_id," "$FILE" | cut -d"," -f2)
                        price=$(grep "^$item_id," "$FILE" | cut -d"," -f5)
                        echo "$item_id,$item_name,$quantity,$price" >> "$CART_FILE"
                        zenity --info --text="Item '$item_name' added to cart successfully."
                    else
                        zenity --error --text="Insufficient quantity in inventory."
                    fi
                else
                    zenity --error --text="Item ID not found."
                fi
                ;;
            "Generate Bill")
                total=0
                bill_content="ItemID,ItemName,Quantity,Price,Amount\n"
                while IFS="," read -r item_id item_name quantity price; do
                    amount=$(echo "$price * $quantity" | bc)
                    total=$(echo "$total + $amount" | bc)
                    bill_content+="$item_id,$item_name,$quantity,$price,$amount\n"
                done < <(tail -n +2 "$CART_FILE")

                zenity --text-info --title="Bill" --width=600 --height=400 --filename=<(echo -e "$bill_content\nTotal Amount: $total")
                echo "ItemID,ItemName,Quantity,Price" > "$CART_FILE" # Clear the cart
                ;;
            "Logout")
                break
                ;;
            *)
                zenity --error --text="Invalid choice."
                ;;
        esac
    done
}

# Manage inventory functionality
manage_inventory() {
    while true; do
        choice=$(zenity --list --title="Inventory Management System" \
                       --column="Option" --height=300 --width=400 \
                       "Add Item" "View Inventory" "Update Item Quantity" "Delete Item" "Generate Report" "Exit")

        case $choice in
            "Add Item")
                item_id=$(zenity --entry --title="Add Item" --text="Enter Item ID:")
                item_name=$(zenity --entry --title="Add Item" --text="Enter Item Name:")
                category=$(zenity --entry --title="Add Item" --text="Enter Category:")

                while true; do
                    quantity=$(zenity --entry --title="Add Item" --text="Enter Quantity:" --entry-text="0")
                    if [[ "$quantity" =~ ^[0-9]+$ ]]; then
                        break
                    else
                        zenity --error --text="Please enter a valid number for quantity."
                    fi
                done

                while true; do
                    price=$(zenity --entry --title="Add Item" --text="Enter Price:" --entry-text="0.00")
                    if [[ "$price" =~ ^[0-9]+(\.[0-9]{1,2})?$ ]]; then
                        break
                    else
                        zenity --error --text="Please enter a valid price."
                    fi
                done

                last_updated=$(date +%Y-%m-%d)
                echo "$item_id,$item_name,$category,$quantity,$price,$last_updated" >> "$FILE"
                zenity --info --text="Item added successfully."
                ;;

            "View Inventory")
                inventory=$(column -s "," -t "$FILE")
                zenity --text-info --title="Inventory List" --width=600 --height=400 --filename=<(echo "$inventory")
                ;;

            "Update Item Quantity")
                item_id=$(zenity --entry --title="Update Item Quantity" --text="Enter Item ID to update:")

                if grep -q "^$item_id," "$FILE"; then
                    new_quantity=$(zenity --entry --title="Update Quantity" --text="Enter new quantity:" --entry-text="0")
                    last_updated=$(date +%Y-%m-%d)
                    awk -F"," -v id=$item_id -v qty=$new_quantity -v date=$last_updated \
                        'BEGIN {OFS=","} {if ($1 == id) $4=qty; if ($1 == id) $6=date; print $0}' "$FILE" > temp && mv temp "$FILE"
                    zenity --info --text="Quantity updated successfully."
                else
                    zenity --error --text="Item ID not found."
                fi
                ;;

            "Delete Item")
                item_id=$(zenity --entry --title="Delete Item" --text="Enter Item ID to delete:")

                if grep -q "^$item_id," "$FILE"; then
                    grep -v "^$item_id," "$FILE" > temp && mv temp "$FILE"
                    zenity --info --text="Item deleted successfully."
                else
                    zenity --error --text="Item ID not found."
                fi
                ;;

            "Generate Report")
                awk -F"," 'BEGIN {OFS=","; print "ItemID,ItemName,Category,Quantity,Price,LastUpdated"} {if (NR>1) print $0}' "$FILE" > report.csv
                zenity --info --text="Report generated successfully and saved as report.csv."
                ;;

            "Exit")
                break
                ;;

            *)
                zenity --error --text="Invalid choice. Please try again."
                ;;
        esac
    done
}

# Main Interface
while true; do
    login_choice=$(zenity --list --title="Login" \
                   --column="Option" --height=200 --width=300 \
                   "Admin Login" "User Login" "Exit")

    case $login_choice in
        "Admin Login")
            admin_password=$(zenity --password --title="Admin Login" --text="Enter Admin Password:")
            saved_password=$(grep "^admin:" "$PASSWORD_FILE" | cut -d":" -f2)

            if [ "$admin_password" == "$saved_password" ]; then
                admin_interface
            else
                zenity --error --text="Incorrect password."
            fi
            ;;
        "User Login")
            user_interface
            ;;
        "Exit")
            break
            ;;
        *)
            zenity --error --text="Invalid choice."
            ;;
    esac

done
