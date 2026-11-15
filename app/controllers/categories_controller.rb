# Deleting one of the person's categories, from the memory form's "Editar categorias" (creating or
# editing a memory). Reached
# through Current.user.categories, so another person's category answers 404.
class CategoriesController < ApplicationController
  # Deletes the category and leaves its memories without one — never deletes a memory. The form
  # stays open with whatever was typed in it: the Turbo Stream only takes the category out of the
  # picker.
  def destroy
    @category = Current.user.categories.find(params[:id])
    @category.destroy!

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_back fallback_location: new_memory_path }
    end
  end
end
